import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scanai/core/token_storage.dart';
import 'package:scanai/features/auth/application/profile_controller.dart';
import 'package:scanai/features/auth/data/profile_repository.dart';
import 'package:scanai/features/auth/data/user_profile.dart';
import 'package:scanai/features/auth/presentation/profile_screen.dart';

void main() {
  test('profile repository sends full_name and parses the response', () async {
    final adapter = _ProfileAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    final repository = ProfileRepository(dio: dio);

    final profile = await repository.updateMe('Ada Lovelace');

    expect(adapter.lastMethod, 'PUT');
    expect(adapter.lastPath, '/api/v1/users/me');
    expect(adapter.lastBody, {'full_name': 'Ada Lovelace'});
    expect(profile.email, 'ada@example.com');
    expect(profile.fullName, 'Ada Lovelace');
  });

  test(
    'session restoration skips profile loading without stored tokens',
    () async {
      final storage = _MemoryTokenStorage();
      final repository = _MemoryProfileRepository();
      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          profileRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      expect(await container.read(sessionRestoreProvider.future), isFalse);
      expect(repository.getCalls, 0);
    },
  );

  test(
    'session restoration validates saved tokens through the profile API',
    () async {
      final storage = _MemoryTokenStorage(
        accessToken: 'access',
        refreshToken: 'refresh',
      );
      final repository = _MemoryProfileRepository();
      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          profileRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      expect(await container.read(sessionRestoreProvider.future), isTrue);
      expect(repository.getCalls, 1);
    },
  );

  testWidgets('profile screen loads and updates the optional full name', (
    tester,
  ) async {
    final repository = _MemoryProfileRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [profileRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mon profil'), findsOneWidget);
    expect(find.text('Adresse e-mail'), findsOneWidget);
    expect(find.text('Nom complet (facultatif)'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('profile-full-name')),
      'Ada Lovelace',
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(repository.updatedFullName, 'Ada Lovelace');
    expect(find.text('Profil mis à jour.'), findsOneWidget);
  });
}

class _MemoryTokenStorage extends TokenStorage {
  _MemoryTokenStorage({this.accessToken, this.refreshToken});

  final String? accessToken;
  final String? refreshToken;

  @override
  Future<String?> readAccess() async => accessToken;

  @override
  Future<String?> readRefresh() async => refreshToken;
}

class _MemoryProfileRepository extends ProfileRepository {
  _MemoryProfileRepository() : super(dio: Dio());

  int getCalls = 0;
  String? updatedFullName;

  @override
  Future<UserProfile> getMe() async {
    getCalls++;
    return const UserProfile(
      id: 'user-1',
      email: 'ada@example.com',
      fullName: null,
    );
  }

  @override
  Future<UserProfile> updateMe(String? fullName) async {
    updatedFullName = fullName;
    return UserProfile(
      id: 'user-1',
      email: 'ada@example.com',
      fullName: fullName,
    );
  }
}

class _ProfileAdapter implements HttpClientAdapter {
  String? lastMethod;
  String? lastPath;
  Map<String, dynamic>? lastBody;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastMethod = options.method;
    lastPath = options.path;
    lastBody = options.data as Map<String, dynamic>?;
    return ResponseBody.fromString(
      '{"id":"user-1","email":"ada@example.com","full_name":"Ada Lovelace"}',
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
