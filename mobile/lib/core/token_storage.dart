import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Coffre sécurisé pour les jetons JWT.
class TokenStorage {
  const TokenStorage();

  static const _storage = FlutterSecureStorage();

  Future<void> save(String access, String refresh) async {
    await _storage.write(key: 'access_token', value: access);
    await _storage.write(key: 'refresh_token', value: refresh);
  }

  Future<String?> readAccess() => _storage.read(key: 'access_token');
}
