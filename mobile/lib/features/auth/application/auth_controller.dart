import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../data/auth_repository.dart';

final authRepositoryProvider = Provider(
  (ref) => AuthRepository(dio: ref.watch(apiDioProvider)),
);

/// État d'une action : repos / chargement / erreur.
class AuthController extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> login(String email, String password) =>
      _run((repo) => repo.login(email, password));

  Future<bool> logout() => _run((repo) => repo.logout());

  /// Inscription puis connexion directe.
  Future<bool> register(String email, String password) => _run((repo) async {
    await repo.register(email, password);
    await repo.login(email, password);
  });

  Future<bool> _run(Future<void> Function(AuthRepository) action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => action(ref.read(authRepositoryProvider)),
    );
    return !state.hasError;
  }
}

final authControllerProvider =
    AsyncNotifierProvider.autoDispose<AuthController, void>(AuthController.new);
