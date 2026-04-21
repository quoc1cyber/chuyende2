import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/models/vsmov_movie_detail.dart';
import '../../../data/models/vsmov_movie_item.dart';
import '../../../data/repositories/vsmov_repository.dart';

/// **Controller** màn Chi tiết phim + đề cử — ưu tiên cache (prefetch), làm mới ngầm.
class MovieDetailController extends ChangeNotifier {
  MovieDetailController(this._repo, this.slug);

  final VsmovRepository _repo;
  final String slug;

  bool loading = true;
  String? error;
  VsmovMovieDetail? detail;
  List<VsmovMovieItem> related = [];

  Future<void> load() async {
    error = null;
    related = [];

    final cached = _repo.peekMovieDetail(slug);
    if (cached != null) {
      detail = cached;
      loading = false;
      notifyListeners();
    } else {
      loading = true;
      notifyListeners();
    }

    try {
      final results = await Future.wait([
        _repo.fetchMovieDetail(slug, forceRefresh: false),
        _repo.fetchMovieList(page: 1, limit: 16).catchError((_) => const VsmovListResult(items: [])),
      ]);
      detail = results[0] as VsmovMovieDetail;
      final list = (results[1] as VsmovListResult).items;
      related = list.where((m) => m.slug != slug).take(5).toList();
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    notifyListeners();

    if (cached != null) {
      unawaited(_revalidateDetailInBackground());
    }
  }

  Future<void> _revalidateDetailInBackground() async {
    try {
      final fresh = await _repo.fetchMovieDetail(slug, forceRefresh: true);
      detail = fresh;
      notifyListeners();
    } catch (_) {}
  }
}
