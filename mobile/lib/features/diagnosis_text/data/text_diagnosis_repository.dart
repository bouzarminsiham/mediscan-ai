import 'package:dio/dio.dart';

import '../../../core/config.dart';
import 'text_diagnosis.dart';

/// Erreur avec un message déjà lisible par l'utilisateur.
class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class TextDiagnosisRepository {
  TextDiagnosisRepository({Dio? dio})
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

  Future<TextDiagnosis> analyze(String symptoms) async {
    try {
      final response = await _dio.post(
        '/api/v1/diagnoses/text',
        data: {'symptoms': symptoms},
      );
      return TextDiagnosis.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException(_messageFor(e));
    }
  }

  String _messageFor(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return "Impossible de joindre le serveur. Vérifiez votre connexion.";
      default:
        if (e.response?.statusCode == 422) {
          return "Le texte saisi est invalide. Décrivez vos symptômes en une ou deux phrases.";
        }
        return "Une erreur est survenue. Réessayez dans un instant.";
    }
  }
}
