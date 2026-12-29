import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanai/core/api_client.dart';
import 'package:scanai/core/token_storage.dart';

void main() {
  test('adds access token, refreshes once, and retries the request', () async {
    final storage = _MemoryTokenStorage();
    final adapter = _AuthAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    final refreshDio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    var expiredCalls = 0;
    final client = ApiClient(
      storage: storage,
      onSessionExpired: () => expiredCalls++,
      dio: dio,
      refreshDio: refreshDio,
    );

    final response = await client.dio.get<dynamic>('/api/v1/users/me');

    expect(response.statusCode, 200);
    expect(adapter.refreshCalls, 1);
    expect(adapter.profileAuthorization, [
      'Bearer old-access',
      'Bearer new-access',
    ]);
    expect(storage.accessToken, 'new-access');
    expect(expiredCalls, 0);
  });

  test('clears tokens and signals expiry when refresh fails', () async {
    final storage = _MemoryTokenStorage();
    final adapter = _AuthAdapter(refreshSucceeds: false);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    final refreshDio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    var expiredCalls = 0;
    final client = ApiClient(
      storage: storage,
      onSessionExpired: () => expiredCalls++,
      dio: dio,
      refreshDio: refreshDio,
    );

    await expectLater(
      client.dio.get<dynamic>('/api/v1/users/me'),
      throwsA(isA<DioException>()),
    );

    expect(adapter.refreshCalls, 1);
    expect(storage.accessToken, isNull);
    expect(storage.refreshToken, isNull);
    expect(expiredCalls, 1);
  });

  test(
    'does not refresh twice when the retried request is unauthorized',
    () async {
      final storage = _MemoryTokenStorage();
      final adapter = _AuthAdapter(rejectNewAccess: true);
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = adapter;
      final refreshDio = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = adapter;
      var expiredCalls = 0;
      final client = ApiClient(
        storage: storage,
        onSessionExpired: () => expiredCalls++,
        dio: dio,
        refreshDio: refreshDio,
      );

      await expectLater(
        client.dio.get<dynamic>('/api/v1/users/me'),
        throwsA(isA<DioException>()),
      );

      expect(adapter.refreshCalls, 1);
      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
      expect(expiredCalls, 1);
    },
  );

  test('does not refresh while calling the logout endpoint', () async {
    final storage = _MemoryTokenStorage();
    final adapter = _AuthAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    final refreshDio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    final client = ApiClient(
      storage: storage,
      onSessionExpired: () {},
      dio: dio,
      refreshDio: refreshDio,
    );

    await expectLater(
      client.dio.post<dynamic>(
        '/api/v1/auth/logout',
        data: {'refresh_token': 'valid-refresh'},
      ),
      throwsA(isA<DioException>()),
    );

    expect(adapter.refreshCalls, 0);
    expect(storage.accessToken, 'old-access');
    expect(storage.refreshToken, 'valid-refresh');
  });
}

class _MemoryTokenStorage extends TokenStorage {
  String? accessToken = 'old-access';
  String? refreshToken = 'valid-refresh';

  @override
  Future<String?> readAccess() async => accessToken;

  @override
  Future<String?> readRefresh() async => refreshToken;

  @override
  Future<void> saveAccess(String access) async {
    accessToken = access;
  }

  @override
  Future<void> clear() async {
    accessToken = null;
    refreshToken = null;
  }
}

class _AuthAdapter implements HttpClientAdapter {
  _AuthAdapter({this.refreshSucceeds = true, this.rejectNewAccess = false});

  final bool refreshSucceeds;
  final bool rejectNewAccess;
  int refreshCalls = 0;
  final List<String?> profileAuthorization = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.endsWith('/auth/refresh')) {
      refreshCalls++;
      if (!refreshSucceeds) {
        return ResponseBody.fromString(
          '{"detail":"Invalid or expired token"}',
          401,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      }
      return ResponseBody.fromString(
        '{"access_token":"new-access","token_type":"bearer"}',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }

    profileAuthorization.add(options.headers['Authorization'] as String?);
    if (options.headers['Authorization'] == 'Bearer new-access' &&
        !rejectNewAccess) {
      return ResponseBody.fromString(
        '{"id":"user-1"}',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    return ResponseBody.fromString(
      '{"detail":"Not authenticated"}',
      401,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
