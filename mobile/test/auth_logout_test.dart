import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scanai/core/token_storage.dart';
import 'package:scanai/features/auth/application/auth_controller.dart';
import 'package:scanai/features/auth/data/auth_repository.dart';
import 'package:scanai/main.dart';

void main() {
  test('logout sends the refresh token and clears local storage', () async {
    final storage = _MemoryTokenStorage();
    final adapter = _LogoutAdapter();
    final repository = AuthRepository(
      dio: Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = adapter,
      storage: storage,
    );

    await repository.logout();

    expect(adapter.method, 'POST');
    expect(adapter.path, '/api/v1/auth/logout');
    expect(adapter.body, {'refresh_token': 'refresh-token'});
    expect(storage.accessToken, isNull);
    expect(storage.refreshToken, isNull);
  });

  test(
    'logout clears local storage and reports unconfirmed revocation',
    () async {
      final storage = _MemoryTokenStorage();
      final repository = AuthRepository(
        dio: Dio(BaseOptions(baseUrl: 'https://example.test'))
          ..httpClientAdapter = _LogoutAdapter(fails: true),
        storage: storage,
      );

      await expectLater(
        repository.logout(),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'message',
            contains('révocation distante'),
          ),
        ),
      );

      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
    },
  );

  testWidgets('logout button returns to the login screen', (tester) async {
    final repository = _MemoryAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: AuthenticatedHome()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Déconnexion'));
    await tester.pumpAndSettle();

    expect(repository.logoutCalls, 1);
    expect(find.text('Connexion'), findsOneWidget);
  });
}

class _MemoryTokenStorage extends TokenStorage {
  String? accessToken = 'access-token';
  String? refreshToken = 'refresh-token';

  @override
  Future<String?> readRefresh() async => refreshToken;

  @override
  Future<void> clear() async {
    accessToken = null;
    refreshToken = null;
  }
}

class _LogoutAdapter implements HttpClientAdapter {
  _LogoutAdapter({this.fails = false});

  final bool fails;
  String? method;
  String? path;
  Map<String, dynamic>? body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    method = options.method;
    path = options.path;
    body = options.data as Map<String, dynamic>?;
    if (fails) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return ResponseBody.fromString('', 204);
  }

  @override
  void close({bool force = false}) {}
}

class _MemoryAuthRepository extends AuthRepository {
  _MemoryAuthRepository() : super(dio: Dio());

  int logoutCalls = 0;

  @override
  Future<void> logout() async {
    logoutCalls++;
  }
}
