import 'package:flutter/foundation.dart';

import '../../../data/models/vsmov_movie_detail.dart';
import '../../../data/models/vsmov_movie_item.dart';
import '../../../data/repositories/vsmov_repository.dart';

/// Chi tiết phim + phim liên quan + tập đang chọn (màn xem phim).
class WatchController extends ChangeNotifier {
  WatchController(this._repo, this.slug);

  final VsmovRepository _repo;
  final String slug;

  bool loading = true;
  String? error;
  VsmovMovieDetail? detail;
  List<VsmovMovieItem> related = [];
  int selectedEpisodeIndex = 0;

  Future<void> load() async {
    loading = true;
    error = null;
    detail = null;
    related = [];
    selectedEpisodeIndex = 0;
    notifyListeners();
    try {
      detail = await _repo.fetchMovieDetail(slug);
      try {
        final r = await _repo.fetchMovieList(page: 1, limit: 16);
        related = r.items.where((m) => m.slug != slug).take(5).toList();
      } catch (_) {}
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    notifyListeners();
  }

  void selectEpisode(int index) {
    final links = detail?.embedLinks ?? [];
    if (index < 0 || index >= links.length || index == selectedEpisodeIndex) return;
    selectedEpisodeIndex = index;
    notifyListeners();
  }
}
