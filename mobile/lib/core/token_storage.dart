import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Coffre sécurisé pour les jetons JWT.
class TokenStorage {
  const TokenStorage();

  static const _storage = FlutterSecureStorage();

  Future<void> save(String access, String refresh) async {
    await _storage.write(key: 'access_token', value: access);
    await _storage.write(key: 'refresh_token', value: refresh);
  }

  Future<void> saveAccess(String access) =>
      _storage.write(key: 'access_token', value: access);

  Future<String?> readAccess() => _storage.read(key: 'access_token');

  Future<String?> readRefresh() => _storage.read(key: 'refresh_token');

  Future<void> clear() async {
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
  }
}

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => const TokenStorage(),
);
