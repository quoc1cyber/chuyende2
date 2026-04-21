import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/models/vsmov_movie_detail.dart';
import '../../../data/models/vsmov_movie_item.dart';
import '../../../data/repositories/vsmov_repository.dart';

/// Một hàng trong khu “Phim mới cập nhật” (poster + nhãn từ API chi tiết).
class HomeUpdateEntry {
  HomeUpdateEntry({required this.item, this.detail, this.sectionHint});

  final VsmovMovieItem item;
  final VsmovMovieDetail? detail;

  /// Khi chưa prefetch chi tiết: `'single'` / `'series'` theo bộ lọc `/api/danh-sach?type=`.
  final String? sectionHint;

  String get badge {
    final d = detail;
    if (sectionHint == 'series') return 'Tập mới';
    if (sectionHint == 'single') return 'Phim lẻ';
    if (d == null) return 'Mới cập nhật';
    if (d.type == 'series') return 'Tập mới';
    return 'Phim lẻ';
  }

  String get metaLine {
    final d = detail;
    if (d == null) {
      final q = item.quality;
      if (sectionHint == 'series') {
        return q != null && q.isNotEmpty ? 'Phim bộ · $q · ${item.year}' : 'Phim bộ · ${item.year}';
      }
      if (sectionHint == 'single') {
        if (q != null && q.isNotEmpty) return '$q · ${item.year}';
        return '${item.year}';
      }
      if (q != null && q.isNotEmpty) return '$q · ${item.year}';
      return '${item.year}';
    }
    if (d.type == 'series') {
      return d.episodeCurrent.isNotEmpty ? d.episodeCurrent : 'Phim bộ · ${d.episodeTotal} tập';
    }
    return '${d.quality} · ${d.lang}';
  }

  String get ratingLine => item.voteAverage != null ? item.voteAverage! : '—';
}

/// Poster thịnh hành + thể loại (ưu tiên thể loại từ danh sách API, không cần gọi chi tiết).
class HomeTrendingEntry {
  HomeTrendingEntry({required this.item, this.detail});

  final VsmovMovieItem item;
  final VsmovMovieDetail? detail;

  String? get genreName {
    if (item.categoryNames.isNotEmpty) return item.categoryNames.first;
    if (detail != null && detail!.category.isNotEmpty) return detail!.category.first.name;
    return null;
  }
}

/// Trang chủ: hero (chi tiết), thịnh hành, mới cập nhật — dữ liệu qua [VsmovRepository] (aggregator + cache).
class HomeController extends ChangeNotifier {
  HomeController(this._repo);

  final VsmovRepository _repo;

  bool loading = true;
  String? error;

  VsmovMovieItem? featured;
  VsmovMovieDetail? heroDetail;

  List<VsmovMovieItem> latest = [];
  List<HomeTrendingEntry> trending = [];
  List<HomeUpdateEntry> updates = [];
  /// `/api/danh-sach?type=single` — phim lẻ.
  List<HomeUpdateEntry> updatesSingle = [];
  /// `/api/danh-sach?type=series` — phim bộ.
  List<HomeUpdateEntry> updatesSeries = [];

  /// Stale-while-revalidate: nếu splash đã cache → hiển thị ngay, rồi làm mới.
  Future<void> load() async {
    final peek = _repo.peekLatestMovies();
    if (peek != null && peek.isNotEmpty) {
      _applyLatestAndTrendingFromPeek(peek);
      loading = false;
      notifyListeners();
    }

    loading = peek == null || peek.isEmpty;
    error = null;
    notifyListeners();

    try {
      final bundle = await _repo.fetchHomeScreenBundle();

      latest = bundle.latest;
      if (latest.isEmpty) {
        try {
          final r = await _repo.fetchMovieList(page: 1, limit: 12);
          latest = r.items;
        } catch (_) {}
      }
      featured = latest.isNotEmpty ? latest.first : null;

      final trendItems = bundle.trendingItems ?? [];
      trending = trendItems.map((e) => HomeTrendingEntry(item: e, detail: null)).toList();

      heroDetail = featured != null ? await _repo.fetchMovieDetail(featured!.slug, forceRefresh: false) : null;

      final forUpdates = latest.take(8).toList();
      updates = forUpdates.map((e) => HomeUpdateEntry(item: e, detail: null)).toList();

      final singleSeries = await Future.wait<List<HomeUpdateEntry>>([
        _repo
            .fetchMovieList(page: 1, limit: 8, type: 'single')
            .then((r) => r.items.map((e) => HomeUpdateEntry(item: e, detail: null, sectionHint: 'single')).toList())
            .catchError((_) => <HomeUpdateEntry>[]),
        _repo
            .fetchMovieList(page: 1, limit: 8, type: 'series')
            .then((r) => r.items.map((e) => HomeUpdateEntry(item: e, detail: null, sectionHint: 'series')).toList())
            .catchError((_) => <HomeUpdateEntry>[]),
      ]);
      updatesSingle = singleSeries[0];
      updatesSeries = singleSeries[1];

      _repo.prefetchMovieDetails([
        ...latest.take(6).map((e) => e.slug),
        ...trendItems.take(4).map((e) => e.slug),
        ...updatesSingle.take(4).map((e) => e.item.slug),
        ...updatesSeries.take(4).map((e) => e.item.slug),
      ]);

      unawaited(_refreshLatestInBackground());
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    notifyListeners();
  }

  void _applyLatestAndTrendingFromPeek(List<VsmovMovieItem> peek) {
    latest = peek;
    featured = latest.isNotEmpty ? latest.first : null;
    trending = [];
    updates = latest.take(8).map((e) => HomeUpdateEntry(item: e, detail: null)).toList();
  }

  Future<void> _refreshLatestInBackground() async {
    try {
      await _repo.fetchLatestMovies(forceRefresh: true);
      final latestNow = _repo.peekLatestMovies();
      if (latestNow == null || latestNow.isEmpty) return;
      latest = latestNow;
      featured = latest.isNotEmpty ? latest.first : null;
      final trend = await _repo.fetchMovieList(page: 1, limit: 8).catchError((_) => const VsmovListResult(items: []));
      trending = trend.items.map((e) => HomeTrendingEntry(item: e, detail: null)).toList();
      heroDetail = featured != null ? await _repo.fetchMovieDetail(featured!.slug, forceRefresh: false) : null;
      updates = latest.take(8).map((e) => HomeUpdateEntry(item: e, detail: null)).toList();
      try {
        final sr = await Future.wait<VsmovListResult>([
          _repo.fetchMovieList(page: 1, limit: 8, type: 'single'),
          _repo.fetchMovieList(page: 1, limit: 8, type: 'series'),
        ]);
        updatesSingle = sr[0].items.map((e) => HomeUpdateEntry(item: e, detail: null, sectionHint: 'single')).toList();
        updatesSeries = sr[1].items.map((e) => HomeUpdateEntry(item: e, detail: null, sectionHint: 'series')).toList();
      } catch (_) {}
      notifyListeners();
    } catch (_) {}
  }
}
