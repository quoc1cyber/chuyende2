import 'package:flutter/widgets.dart';

import '../../../data/models/vsmov_filter_option.dart';
import '../../../data/models/vsmov_movie_item.dart';
import '../../../data/models/vsmov_pagination.dart';
import '../../../data/repositories/vsmov_repository.dart';

/// Cách sắp xếp danh sách (áp dụng trên dữ liệu trang hiện tại — API không có tham số sort trong client).
enum ExploreSort {
  newest,
  popular,
}

/// Số phim mỗi trang — giữ nhỏ trên Web để giảm decode ảnh đồng thời (tránh giật).
const int explorePageSize = 12;

/// **Controller** màn Khám phá: thể loại / quốc gia + lưới phim + sắp xếp + phân trang.
class ExploreController extends ChangeNotifier {
  ExploreController(this._repo) {
    // Hoãn sau frame đầu: khi vào từ Trang chủ (nhiều ảnh), tránh trùng CPU với dispose/layout route cũ.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_alive) return;
      _bootstrap();
    });
  }

  final VsmovRepository _repo;
  bool _alive = true;

  bool loadingMeta = true;
  List<VsmovFilterOption> categories = [];
  List<VsmovFilterOption> countries = [];

  String? selectedCategorySlug;
  String? selectedCountrySlug;
  ExploreSort sort = ExploreSort.newest;

  bool loadingList = true;
  String? error;
  List<VsmovMovieItem> items = [];
  VsmovPagination? pagination;
  int page = 1;

  /// Tổng từ API (hiển thị badge cạnh « Tất cả » khi không lọc).
  int? get totalForBadge {
    if (selectedCategorySlug != null || selectedCountrySlug != null) return null;
    return pagination?.totalItems;
  }

  @override
  void dispose() {
    _alive = false;
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final meta = await Future.wait<List<VsmovFilterOption>>([
        _repo.fetchCategories(),
        _repo.fetchCountries(),
      ]);
      if (!_alive) return;
      categories = meta[0];
      countries = meta[1];
    } catch (_) {
      /* meta phụ */
    }
    if (!_alive) return;
    loadingMeta = false;
    notifyListeners();
    await loadList(page: 1);
  }

  void setSort(ExploreSort value) {
    if (sort == value) return;
    sort = value;
    _applySort();
    notifyListeners();
  }

  void _applySort() {
    if (items.isEmpty) return;
    final copy = List<VsmovMovieItem>.from(items);
    switch (sort) {
      case ExploreSort.newest:
        copy.sort((a, b) {
          final y = b.year.compareTo(a.year);
          if (y != 0) return y;
          return b.id.compareTo(a.id);
        });
      case ExploreSort.popular:
        copy.sort((a, b) {
          final va = double.tryParse(a.voteAverage ?? '0') ?? 0;
          final vb = double.tryParse(b.voteAverage ?? '0') ?? 0;
          final c = vb.compareTo(va);
          if (c != 0) return c;
          return b.year.compareTo(a.year);
        });
    }
    items = copy;
  }

  Future<void> loadList({int page = 1}) async {
    this.page = page;
    loadingList = true;
    error = null;
    notifyListeners();
    try {
      final VsmovListResult r;
      if (selectedCategorySlug != null && selectedCategorySlug!.isNotEmpty) {
        r = await _repo.fetchByCategory(selectedCategorySlug!, page: page, limit: explorePageSize);
      } else if (selectedCountrySlug != null && selectedCountrySlug!.isNotEmpty) {
        r = await _repo.fetchByCountry(selectedCountrySlug!, page: page, limit: explorePageSize);
      } else {
        r = await _repo.fetchMovieList(page: page, limit: explorePageSize);
      }
      if (!_alive) return;
      items = r.items;
      pagination = r.pagination;
      _applySort();
    } catch (e) {
      if (!_alive) return;
      error = e.toString();
    }
    if (!_alive) return;
    loadingList = false;
    notifyListeners();
  }

  void selectCategory(String? slug) {
    selectedCategorySlug = slug;
    selectedCountrySlug = null;
    loadList(page: 1);
  }

  void selectCountry(String? slug) {
    selectedCountrySlug = slug;
    selectedCategorySlug = null;
    loadList(page: 1);
  }

  void clearFilters() {
    selectedCategorySlug = null;
    selectedCountrySlug = null;
    loadList(page: 1);
  }
}
