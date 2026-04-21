import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/constants/api_constants.dart';

/// Gọi api.themoviedb.org (CORS cho phép trên Web) — làm giàu cast / metadata.
class TmdbApiClient {
  TmdbApiClient() : _dio = Dio(
        BaseOptions(
          baseUrl: 'https://api.themoviedb.org/3',
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 12),
          headers: const {'Accept': 'application/json'},
        ),
      );

  final Dio _dio;

  bool get isConfigured => ApiConstants.tmdbApiKey.trim().isNotEmpty;

  /// Chi tiết phim/TV + credits (append) trong một request.
  Future<Map<String, dynamic>?> getWithCredits({
    required String media, // "movie" | "tv"
    required String id,
  }) async {
    if (!isConfigured) return null;
    final append = media == 'tv' ? 'credits,content_ratings' : 'credits,release_dates';
    try {
      final res = await _dio.get<dynamic>(
        '/$media/$id',
        queryParameters: <String, dynamic>{
          'api_key': ApiConstants.tmdbApiKey.trim(),
          'append_to_response': append,
        },
      );
      final data = res.data;
      if (data is Map<String, dynamic>) return Map<String, dynamic>.from(data);
      if (data is Map) return Map<String, dynamic>.from(data.map((k, v) => MapEntry(k.toString(), v)));
      return null;
    } on DioException catch (e) {
      if (e.response?.data != null) {
        try {
          final raw = e.response!.data;
          if (raw is Map<String, dynamic>) return raw;
          if (raw is String) {
            final d = jsonDecode(raw);
            if (d is Map<String, dynamic>) return d;
          }
        } catch (_) {}
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
