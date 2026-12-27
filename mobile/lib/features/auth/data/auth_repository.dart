import 'package:dio/dio.dart';

import '../../../core/config.dart';
import '../../../core/token_storage.dart';

/// Erreur avec un message lisible par l'utilisateur.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Seul endroit qui parle au backend pour l'authentification.
class AuthRepository {
  AuthRepository({Dio? dio, this.storage = const TokenStorage()})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: kApiBaseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 30),
            ),
          );

  final Dio _dio;
  final TokenStorage storage;

  Future<void> register(String email, String password) async {
    await _post('register', email, password);
  }

  Future<void> login(String email, String password) async {
    final data = await _post('login', email, password);
    await storage.save(
      data['access_token'] as String,
      data['refresh_token'] as String,
    );
  }

  Future<Map<String, dynamic>> _post(
    String route,
    String email,
    String password,
  ) async {
    try {
      final response = await _dio.post(
        '/api/v1/auth/$route',
        data: {'email': email, 'password': password},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AuthException(switch (e.response?.statusCode) {
        401 => 'Email ou mot de passe incorrect.',
        409 => 'Un compte existe déjà avec cet email.',
        422 =>
          'Email invalide, ou mot de passe trop faible (8 caractères, '
              'avec au moins une lettre et un chiffre).',
        null => 'Impossible de joindre le serveur.',
        _ => 'Une erreur est survenue. Réessayez.',
      });
    }
  }
}
