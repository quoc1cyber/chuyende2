import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;

import '../../core/constants/api_constants.dart';

/// Client HTTP gọi REST VSMOV (chỉ GET, JSON UTF-8). Dùng Dio + cache bộ nhớ (GET).
class VsmovApiClient {
  VsmovApiClient() : _cacheStore = MemCacheStore(maxSize: 10485760, maxEntrySize: 2097152) {
    _dio = Dio(
      BaseOptions(
        headers: _headers,
        connectTimeout: const Duration(seconds: 45),
        receiveTimeout: const Duration(seconds: 45),
        validateStatus: (s) => s != null && s < 600,
      ),
    );
    _dio.interceptors.add(
      DioCacheInterceptor(
        options: CacheOptions(
          store: _cacheStore,
          policy: CachePolicy.request,
          maxStale: const Duration(minutes: 8),
          priority: CachePriority.normal,
          hitCacheOnNetworkFailure: true,
        ),
      ),
    );
  }

  late final Dio _dio;
  final CacheStore _cacheStore;

  /// Header giống trình duyệt — một số proxy/CDN chặn User-Agent lạ.
  static final _headers = <String, String>{
    'Accept': 'application/json, text/plain, */*',
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
  };

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = ApiConstants.vsmovBase.replaceAll(RegExp(r'/$'), '');
    final p = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$base$p').replace(queryParameters: query);
  }

  /// Tắt: `--dart-define=VSMOV_CORS_PROXY=false`
  bool get _useWebProxy {
    if (!kIsWeb) return false;
    const v = String.fromEnvironment('VSMOV_CORS_PROXY', defaultValue: 'auto');
    if (v == '0' || v == 'false' || v == 'off') return false;
    return true;
  }

  Uri? _customProxyUri(Uri target) {
    final prefix = ApiConstants.vsmovWebProxy.trim();
    if (prefix.isEmpty) return null;
    final enc = Uri.encodeComponent(target.toString());
    if (prefix.contains('{url}')) {
      return Uri.parse(prefix.replaceFirst('{url}', enc));
    }
    return Uri.parse('$prefix$enc');
  }

  Future<Map<String, dynamic>> getJson(String path, [Map<String, String>? query]) async {
    final target = _uri(path, query);

    if (kIsWeb && _useWebProxy) {
      return _getJsonWeb(target);
    }

    final bytes = await _dioGetBytes(target);
    return _decodeJsonObject(bytes);
  }

  /// Xóa cache phản hồi HTTP (ví dụ sau khi repository xóa cache logic).
  Future<void> clearResponseCache() => _cacheStore.clean();

  Future<void> close() async {
    _dio.close();
    await _cacheStore.close();
  }

  Future<List<int>> _dioGetBytes(Uri uri) async {
    try {
      final res = await _dio.getUri<List<int>>(
        uri,
        options: Options(
          headers: _headers,
          responseType: ResponseType.bytes,
        ),
      );
      final code = res.statusCode ?? 0;
      if (code < 200 || code >= 300) {
        final body = res.data != null ? utf8.decode(res.data!) : '';
        throw VsmovApiException(code, body);
      }
      return res.data ?? [];
    } on DioException catch (e) {
      if (e.response != null) {
        final code = e.response!.statusCode ?? 0;
        final raw = e.response!.data;
        final body = raw is List<int> ? utf8.decode(raw) : raw?.toString() ?? '';
        throw VsmovApiException(code, body);
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _getJsonWeb(Uri target) async {
    final attempts = <Future<Map<String, dynamic>> Function()>[];

    final custom = _customProxyUri(target);
    if (custom != null) {
      attempts.add(() => _getJsonFromUri(custom));
    }

    attempts.addAll([
      () => _alloriginsGet(target),
      () => _getJsonFromUri(
            Uri.parse('https://api.codetabs.com/v1/proxy?quest=${Uri.encodeComponent(target.toString())}'),
          ),
      () => _getJsonFromUri(
            Uri.parse('https://api.allorigins.win/raw?url=${Uri.encodeComponent(target.toString())}'),
          ),
      () => _getJsonFromUri(
            Uri.parse('https://corsproxy.io/?${Uri.encodeComponent(target.toString())}'),
          ),
    ]);

    Object? lastErr;
    for (final run in attempts) {
      try {
        return await run();
      } catch (e, st) {
        lastErr = e;
        debugPrint('VSMOV web proxy attempt failed: $e\n$st');
      }
    }

    if (lastErr != null) throw lastErr;
    throw StateError(
      'Không gọi được API trên Web (mọi proxy đều lỗi). Gợi ý: chạy `flutter run -d windows` hoặc Android; '
      'hoặc tạo Cloudflare Worker proxy và thêm --dart-define=VSMOV_WEB_PROXY=https://xxx.workers.dev/?url=',
    );
  }

  Future<Map<String, dynamic>> _getJsonFromUri(Uri proxyUri) async {
    final bytes = await _dioGetBytes(proxyUri);
    return _decodeJsonObject(bytes);
  }

  Future<Map<String, dynamic>> _alloriginsGet(Uri target) async {
    final u = Uri.parse('https://api.allorigins.win/get?url=${Uri.encodeComponent(target.toString())}');
    final bytes = await _dioGetBytes(u);
    final outer = jsonDecode(utf8.decode(bytes));
    if (outer is! Map<String, dynamic>) {
      throw const FormatException('allorigins: không phải object');
    }
    final contents = outer['contents'];
    if (contents is! String) {
      throw const FormatException('allorigins: thiếu contents');
    }
    final inner = jsonDecode(contents);
    if (inner is Map<String, dynamic>) return inner;
    throw const FormatException('Phản hồi JSON không phải object');
  }

  Map<String, dynamic> _decodeJsonObject(List<int> bodyBytes) {
    final decoded = jsonDecode(utf8.decode(bodyBytes));
    if (decoded is Map<String, dynamic>) return decoded;
    throw const FormatException('Phản hồi JSON không phải object');
  }
}

class VsmovApiException implements Exception {
  const VsmovApiException(this.statusCode, this.body);
  final int statusCode;
  final String body;

  @override
  String toString() {
    final hint = body.contains('<!DOCTYPE') || body.contains('<html')
        ? ' (server trả HTML — thường do chặn proxy)'
        : '';
    return 'VsmovApiException($statusCode)$hint: ${body.length > 120 ? '${body.substring(0, 120)}...' : body}';
  }
}
