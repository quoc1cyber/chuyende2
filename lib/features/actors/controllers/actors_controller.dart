import 'package:flutter/foundation.dart';

import '../../../data/models/vsmov_actor_credit.dart';
import '../../../data/models/vsmov_movie_detail.dart';
import '../../../data/repositories/vsmov_repository.dart';

/// Danh sách diễn viên theo **một phim** (`?movie=slug`); dữ liệu từ `fetchMovieDetail`.
class ActorsController extends ChangeNotifier {
  ActorsController(this._repo, {this.movieSlug}) : loading = (movieSlug?.trim().isNotEmpty ?? false);

  final VsmovRepository _repo;
  final String? movieSlug;

  static const int perPage = 12;

  bool loading;
  String? error;
  VsmovMovieDetail? detail;
  int page = 1;

  List<VsmovActorCredit> get allCredits => detail?.actors ?? [];

  int get totalPages {
    final n = allCredits.length;
    if (n == 0) return 1;
    return (n + perPage - 1) ~/ perPage;
  }

  List<VsmovActorCredit> get pageCredits {
    final all = allCredits;
    final start = (page - 1) * perPage;
    return all.skip(start).take(perPage).toList();
  }

  Future<void> load() async {
    if (movieSlug == null || movieSlug!.trim().isEmpty) {
      loading = false;
      detail = null;
      error = null;
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    page = 1;
    notifyListeners();
    try {
      detail = await _repo.fetchMovieDetail(movieSlug!.trim());
    } catch (e) {
      error = e.toString();
      detail = null;
    }
    loading = false;
    notifyListeners();
  }

  void goToPage(int p) {
    if (p < 1 || p > totalPages) return;
    page = p;
    notifyListeners();
  }
}
