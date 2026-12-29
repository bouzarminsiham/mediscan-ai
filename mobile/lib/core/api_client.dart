import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config.dart';
import 'token_storage.dart';

final sessionExpiredProvider = StateProvider<bool>((ref) => false);

Dio _createDio() => Dio(
  BaseOptions(
    baseUrl: kApiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 30),
  ),
);

final apiDioProvider = Provider<Dio>((ref) {
  final client = ApiClient(
    storage: ref.watch(tokenStorageProvider),
    onSessionExpired: () {
      ref.read(sessionExpiredProvider.notifier).state = true;
    },
  );
  ref.onDispose(client.close);
  return client.dio;
});

class ApiClient {
  ApiClient({
    required TokenStorage storage,
    required void Function() onSessionExpired,
    Dio? dio,
    Dio? refreshDio,
  }) : dio = dio ?? _createDio(),
       _refreshDio = refreshDio ?? _createDio() {
    this.dio.interceptors.add(
      _AuthInterceptor(
        dio: this.dio,
        refreshDio: _refreshDio,
        storage: storage,
        onSessionExpired: onSessionExpired,
      ),
    );
  }

  final Dio dio;
  final Dio _refreshDio;

  void close() {
    dio.close();
    _refreshDio.close();
  }
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor({
    required Dio dio,
    required Dio refreshDio,
    required TokenStorage storage,
    required void Function() onSessionExpired,
  }) : _dio = dio,
       _refreshDio = refreshDio,
       _storage = storage,
       _onSessionExpired = onSessionExpired;

  final Dio _dio;
  final Dio _refreshDio;
  final TokenStorage _storage;
  final void Function() _onSessionExpired;
  Future<String?>? _refreshInProgress;
  bool _sessionWasExpired = false;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isAuthEndpoint(options.path)) {
      final accessToken = await _storage.readAccess();
      if (accessToken != null) {
        _sessionWasExpired = false;
        options.headers['Authorization'] = 'Bearer $accessToken';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 || _isAuthEndpoint(options.path)) {
      handler.next(err);
      return;
    }

    if (options.extra['authRetry'] == true) {
      await _expireSession();
      handler.next(err);
      return;
    }

    final accessToken = await _refreshAccessToken();
    if (accessToken == null) {
      await _expireSession();
      handler.next(err);
      return;
    }

    options
      ..extra['authRetry'] = true
      ..headers['Authorization'] = 'Bearer $accessToken';
    try {
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  bool _isAuthEndpoint(String path) =>
      path.endsWith('/auth/register') ||
      path.endsWith('/auth/login') ||
      path.endsWith('/auth/refresh') ||
      path.endsWith('/auth/logout');

  Future<String?> _refreshAccessToken() async {
    final pendingRefresh = _refreshInProgress;
    if (pendingRefresh != null) {
      return pendingRefresh;
    }

    final refresh = _requestNewAccessToken();
    _refreshInProgress = refresh;
    try {
      return await refresh;
    } finally {
      _refreshInProgress = null;
    }
  }

  Future<String?> _requestNewAccessToken() async {
    final refreshToken = await _storage.readRefresh();
    if (refreshToken == null) {
      return null;
    }

    try {
      final response = await _refreshDio.post<dynamic>(
        '/api/v1/auth/refresh',
        data: {'refresh_token': refreshToken},
      );
      final data = response.data;
      final accessToken = data is Map ? data['access_token'] : null;
      if (accessToken is! String || accessToken.isEmpty) {
        return null;
      }
      await _storage.saveAccess(accessToken);
      return accessToken;
    } on DioException {
      return null;
    }
  }

  Future<void> _expireSession() async {
    await _storage.clear();
    if (_sessionWasExpired) {
      return;
    }
    _sessionWasExpired = true;
    _onSessionExpired();
  }
}
