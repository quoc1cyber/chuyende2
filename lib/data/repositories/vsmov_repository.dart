import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/api_constants.dart';
import '../models/home_screen_bundle.dart';
import '../models/vsmov_filter_option.dart';
import '../models/vsmov_movie_detail.dart';
import '../models/vsmov_movie_item.dart';
import '../models/vsmov_pagination.dart';
import '../parsing/tmdb_enrichment.dart';
import '../parsing/vsmov_isolate_parsing.dart';
import '../remote/tmdb_api_client.dart';
import '../remote/vsmov_api_client.dart';

class VsmovListResult {
  const VsmovListResult({required this.items, this.pagination});

  final List<VsmovMovieItem> items;
  final VsmovPagination? pagination;
}

/// **Model** + truy cập dữ liệu — cache bộ nhớ, TTL, prefetch, gom batch (aggregator).
class VsmovRepository {
  VsmovRepository(this._api);

  final VsmovApiClient _api;
  final TmdbApiClient _tmdb = TmdbApiClient();

  final Map<String, VsmovMovieDetail> _detailBySlug = {};
  List<VsmovMovieItem>? _cachedLatest;
  DateTime? _latestFetchedAt;

  List<VsmovFilterOption>? _cachedCategories;
  DateTime? _categoriesFetchedAt;
  List<VsmovFilterOption>? _cachedCountries;
  DateTime? _countriesFetchedAt;

  final Set<String> _prefetchInFlight = {};

  static const int _isolateItemThreshold = 36;
  static const Duration _latestTtl = Duration(minutes: 8);
  static const Duration _metaTtl = Duration(minutes: 45);

  static bool _ok(dynamic status) => status == true || status == 'success';

  static int _rawListLength(Map<String, dynamic> json) {
    if (json['items'] is List) return (json['items'] as List).length;
    if (json['data'] is List) return (json['data'] as List).length;
    if (json['data'] is Map<String, dynamic>) {
      final d = json['data'] as Map<String, dynamic>;
      if (d['items'] is List) return (d['items'] as List).length;
      if (d['movies'] is List) return (d['movies'] as List).length;
    }
    return 0;
  }

  Map<String, String> _mergeQuery(Map<String, String> base, Map<String, String>? extra) {
    final merged = Map<String, String>.from(base);
    final fromEnv = ApiConstants.listExtraQueryParams;
    if (fromEnv.isNotEmpty) merged.addAll(fromEnv);
    if (extra != null && extra.isNotEmpty) merged.addAll(extra);
    return merged;
  }

  /// Gọi khi splash — **một lần** gom: latest + thể loại + quốc gia (prefetch Khám phá).
  Future<void> warmBootstrap() async {
    await Future.wait<Object?>([
      fetchLatestMovies(forceRefresh: false).catchError((_) => <VsmovMovieItem>[]),
      fetchCategories(forceRefresh: false).catchError((_) => <VsmovFilterOption>[]),
      fetchCountries(forceRefresh: false).catchError((_) => <VsmovFilterOption>[]),
    ]);
  }

  /// Trang chủ đọc cache đồng bộ (sau splash) để SWR / hiển thị nhanh.
  List<VsmovMovieItem>? peekLatestMovies() => _cachedLatest;

  VsmovMovieDetail? peekMovieDetail(String slug) {
    final k = slug.trim();
    if (k.isEmpty) return null;
    return _detailBySlug[k];
  }

  void clearLatestCache() {
    _cachedLatest = null;
    _latestFetchedAt = null;
    unawaited(_api.clearResponseCache());
  }

  void clearDetailCache() {
    _detailBySlug.clear();
  }

  /// Prefetch chi tiết (hàng đợi, giới hạn) — khi hover / trước khi push route.
  void prefetchMovieDetails(Iterable<String> slugs, {int max = 8}) {
    var n = 0;
    for (final raw in slugs) {
      if (n >= max) break;
      final s = raw.trim();
      if (s.isEmpty) continue;
      if (_detailBySlug.containsKey(s) || _prefetchInFlight.contains(s)) continue;
      _prefetchInFlight.add(s);
      n++;
      unawaited(
        fetchMovieDetail(s, forceRefresh: false).whenComplete(() {
          _prefetchInFlight.remove(s);
        }),
      );
    }
  }

  /// **Aggregator** — một `Future.wait` cho latest + trending (song song).
  Future<HomeScreenBundle> fetchHomeScreenBundle({Map<String, String>? listExtraQuery}) async {
    final pair = await Future.wait<Object?>([
      fetchLatestMovies(forceRefresh: false),
      fetchMovieList(page: 1, limit: 8, extraQuery: listExtraQuery).catchError((_) => const VsmovListResult(items: [])),
    ]);
    final latest = pair[0]! as List<VsmovMovieItem>;
    final trend = pair[1]! as VsmovListResult;
    return HomeScreenBundle(
      latest: latest,
      trendingItems: trend.items,
      trendingPagination: trend.pagination,
    );
  }

  List<VsmovMovieItem> _parseItems(Map<String, dynamic> json) {
    List<dynamic>? raw;
    if (json['items'] is List) {
      raw = json['items'] as List<dynamic>;
    } else if (json['data'] is List) {
      raw = json['data'] as List<dynamic>;
    } else if (json['data'] is Map<String, dynamic>) {
      final d = json['data'] as Map<String, dynamic>;
      if (d['items'] is List) {
        raw = d['items'] as List<dynamic>;
      } else if (d['movies'] is List) {
        raw = d['movies'] as List<dynamic>;
      }
    }
    if (raw == null) return [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(VsmovMovieItem.fromJson)
        .toList();
  }

  Future<List<VsmovMovieItem>> _parseItemsAsync(Map<String, dynamic> json) async {
    if (_rawListLength(json) >= _isolateItemThreshold) {
      return compute(isolateParseMovieItems, json);
    }
    return _parseItems(json);
  }

  VsmovPagination? _parsePagination(Map<String, dynamic> json) {
    if (json['pagination'] is Map<String, dynamic>) {
      return VsmovPagination.tryParse(json['pagination'] as Map<String, dynamic>);
    }
    final d = json['data'];
    if (d is Map<String, dynamic> && d['pagination'] is Map<String, dynamic>) {
      return VsmovPagination.tryParse(d['pagination'] as Map<String, dynamic>);
    }
    return null;
  }

  Future<VsmovPagination?> _parsePaginationAsync(Map<String, dynamic> json) async {
    if (_rawListLength(json) >= _isolateItemThreshold) {
      return compute(isolateParsePagination, json);
    }
    return _parsePagination(json);
  }

  Future<List<VsmovMovieItem>> _fetchLatestFromNetwork() async {
    final json = await _api.getJson('/api/danh-sach/phim-moi-cap-nhat');
    if (!_ok(json['status'])) {
      throw StateError('API trả status=${json['status']}');
    }
    _cachedLatest = await _parseItemsAsync(json);
    _latestFetchedAt = DateTime.now();
    return _cachedLatest!;
  }

  /// Phim mới — TTL + stale-while-revalidate (trả cache cũ, làm mới ngầm khi hết hạn).
  Future<List<VsmovMovieItem>> fetchLatestMovies({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedLatest != null && _latestFetchedAt != null) {
      final age = DateTime.now().difference(_latestFetchedAt!);
      if (age < _latestTtl) {
        return _cachedLatest!;
      }
      unawaited(_fetchLatestFromNetwork().catchError((_) => <VsmovMovieItem>[]));
      return _cachedLatest!;
    }
    if (!forceRefresh && _cachedLatest != null) {
      return _cachedLatest!;
    }
    return _fetchLatestFromNetwork();
  }

  Future<VsmovListResult> fetchMovieList({
    int page = 1,
    int limit = 24,
    String? type,
    Map<String, String>? extraQuery,
  }) async {
    final q = _mergeQuery(
      {
        'page': '$page',
        'limit': '$limit',
        if (type != null && type.isNotEmpty) 'type': type,
      },
      extraQuery,
    );
    final json = await _api.getJson('/api/danh-sach', q);
    if (!_ok(json['status'])) throw StateError('fetchMovieList: ${json['status']}');
    final items = await _parseItemsAsync(json);
    final pagination = await _parsePaginationAsync(json);
    return VsmovListResult(
      items: items,
      pagination: pagination,
    );
  }

  Future<VsmovListResult> search(String keyword, {int page = 1, int limit = 24, Map<String, String>? extraQuery}) async {
    final q = _mergeQuery(
      {
        'keyword': keyword,
        'page': '$page',
        'limit': '$limit',
      },
      extraQuery,
    );
    final json = await _api.getJson('/api/tim-kiem', q);
    if (!_ok(json['status'])) throw StateError('search: ${json['status']}');
    final items = await _parseItemsAsync(json);
    final pagination = await _parsePaginationAsync(json);
    return VsmovListResult(
      items: items,
      pagination: pagination,
    );
  }

  Future<VsmovMovieDetail> fetchMovieDetail(String slug, {bool forceRefresh = false}) async {
    final k = slug.trim();
    if (k.isEmpty) throw ArgumentError('slug');
    if (forceRefresh) {
      _detailBySlug.remove(k);
    } else {
      final hit = _detailBySlug[k];
      if (hit != null) return hit;
    }
    final json = await _api.getJson('/api/phim/$k');
    if (!_ok(json['status'])) throw StateError('fetchMovieDetail: ${json['status']}');
    final m = json['movie'];
    if (m is! Map<String, dynamic>) throw StateError('Thiếu movie');
    final eps = json['episodes'];
    final epList = eps is List ? eps : null;
    VsmovMovieDetail d;
    if (epList != null && epList.length > 80) {
      d = await compute(
        isolateParseMovieDetail,
        <String, dynamic>{'movie': m, 'episodes': epList},
      );
    } else {
      d = VsmovMovieDetail.fromJson(m, epList);
    }
    d = await _enrichDetailWithTmdb(d);
    _detailBySlug[k] = d;
    return d;
  }

  /// Theo [tài liệu VSMOV](https://vsmov.com/api-document) phim chỉ có `actor` dạng tên; ảnh/vai khớp TMDB.
  Future<VsmovMovieDetail> _enrichDetailWithTmdb(VsmovMovieDetail d) async {
    if (!_tmdb.isConfigured) return d;
    final movie = d.raw;
    final tmdb = movie['tmdb'];
    if (tmdb is! Map<String, dynamic>) return d;
    final id = tmdb['id']?.toString().trim();
    if (id == null || id.isEmpty) return d;
    final typeRaw = tmdb['type']?.toString().toLowerCase() ?? '';
    final seriesFallback = movie['type']?.toString().toLowerCase() == 'series';
    final media = (typeRaw == 'tv' || typeRaw == 'series' || seriesFallback) ? 'tv' : 'movie';
    try {
      final json = await _tmdb.getWithCredits(media: media, id: id);
      if (json == null) return d;
      final parsed = parseTmdbDetailForEnrichment(json, isTv: media == 'tv');
      return d.applyTmdbEnrichment(parsed);
    } catch (_) {
      return d;
    }
  }

  Future<VsmovListResult> fetchByCategory(String categorySlug, {int page = 1, int limit = 24, Map<String, String>? extraQuery}) async {
    final q = _mergeQuery(
      {'page': '$page', 'limit': '$limit'},
      extraQuery,
    );
    final json = await _api.getJson('/api/the-loai/$categorySlug', q);
    if (!_ok(json['status'])) throw StateError('fetchByCategory: ${json['status']}');
    final items = await _parseItemsAsync(json);
    final pagination = await _parsePaginationAsync(json);
    return VsmovListResult(
      items: items,
      pagination: pagination,
    );
  }

  Future<VsmovListResult> fetchByCountry(String countrySlug, {int page = 1, int limit = 24, Map<String, String>? extraQuery}) async {
    final q = _mergeQuery(
      {'page': '$page', 'limit': '$limit'},
      extraQuery,
    );
    final json = await _api.getJson('/api/quoc-gia/$countrySlug', q);
    if (!_ok(json['status'])) throw StateError('fetchByCountry: ${json['status']}');
    final items = await _parseItemsAsync(json);
    final pagination = await _parsePaginationAsync(json);
    return VsmovListResult(
      items: items,
      pagination: pagination,
    );
  }

  Future<List<VsmovFilterOption>> fetchCategories({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCategories != null && _categoriesFetchedAt != null) {
      if (DateTime.now().difference(_categoriesFetchedAt!) < _metaTtl) {
        return _cachedCategories!;
      }
    }
    final json = await _api.getJson('/api/the-loai');
    if (!_ok(json['status'])) return [];
    final List<VsmovFilterOption> out;
    if (_rawListLength(json) >= _isolateItemThreshold || _estimateJsonWeight(json) > 48000) {
      out = await compute(isolateParseFilterOptions, json);
    } else {
      out = _parseFilterOptions(json);
    }
    _cachedCategories = out;
    _categoriesFetchedAt = DateTime.now();
    return out;
  }

  Future<List<VsmovFilterOption>> fetchCountries({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCountries != null && _countriesFetchedAt != null) {
      if (DateTime.now().difference(_countriesFetchedAt!) < _metaTtl) {
        return _cachedCountries!;
      }
    }
    final json = await _api.getJson('/api/quoc-gia');
    if (!_ok(json['status'])) return [];
    final List<VsmovFilterOption> out;
    if (_rawListLength(json) >= _isolateItemThreshold || _estimateJsonWeight(json) > 48000) {
      out = await compute(isolateParseFilterOptions, json);
    } else {
      out = _parseFilterOptions(json);
    }
    _cachedCountries = out;
    _countriesFetchedAt = DateTime.now();
    return out;
  }

  static int _estimateJsonWeight(Map<String, dynamic> json) {
    try {
      return json.toString().length;
    } catch (_) {
      return 0;
    }
  }

  List<VsmovFilterOption> _parseFilterOptions(Map<String, dynamic> json) {
    Map<String, dynamic>? data;
    if (json['data'] is Map<String, dynamic>) {
      data = json['data'] as Map<String, dynamic>;
    } else {
      data = json;
    }
    final items = data['items'];
    if (items is! List) return [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(VsmovFilterOption.fromJson)
        .toList();
  }
}
