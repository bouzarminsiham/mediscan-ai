import 'package:dio/dio.dart';

import 'user_profile.dart';

class ProfileException implements Exception {
  const ProfileException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ProfileRepository {
  const ProfileRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<UserProfile> getMe() async {
    try {
      final response = await _dio.get<dynamic>('/api/v1/users/me');
      return UserProfile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ProfileException(_messageFor(error));
    }
  }

  Future<UserProfile> updateMe(String? fullName) async {
    try {
      final response = await _dio.put<dynamic>(
        '/api/v1/users/me',
        data: {'full_name': fullName},
      );
      return UserProfile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ProfileException(_messageFor(error));
    }
  }

  String _messageFor(DioException error) =>
      switch (error.response?.statusCode) {
        401 => 'Votre session a expiré. Reconnectez-vous.',
        422 => 'Le nom complet ne peut pas dépasser 120 caractères.',
        503 => 'Le profil est temporairement indisponible.',
        null => 'Impossible de joindre le serveur.',
        _ => 'Une erreur est survenue. Réessayez.',
      };
}
