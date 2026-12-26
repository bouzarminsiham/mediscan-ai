
import 'package:dio/dio.dart';

import '../../../core/config.dart';

class AdviceRepository {
  AdviceRepository({Dio? dio})
      : _dio = dio ?? Dio(
          BaseOptions(
            baseUrl: kApiBaseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
          ),
        );

  final Dio _dio;

  /// Récupère la liste des conseils depuis le backend.
  Future<List<Map<String, dynamic>>> getAdvice() async {
    try {
      final response = await _dio.get('/api/v1/advice');

      final data = response.data;

      if (data is List) {
        return data
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      }

      if (data is Map && data['items'] is List) {
        return (data['items'] as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      }

      throw const FormatException(
        'Format de réponse des conseils invalide.',
      );
    } on DioException {
      rethrow;
    }
  }

  /// Récupère un conseil à partir de son identifiant.
  Future<Map<String, dynamic>> getAdviceById(String id) async {
    try {
      final response = await _dio.get('/api/v1/advice/$id');

      if (response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }

      throw const FormatException(
        'Format de réponse du conseil invalide.',
      );
    } on DioException {
      rethrow;
    }
  }
}
