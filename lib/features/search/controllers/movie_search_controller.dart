import 'package:flutter/foundation.dart';

import '../../../data/models/vsmov_filter_option.dart';
import '../../../data/models/vsmov_movie_item.dart';
import '../../../data/models/vsmov_pagination.dart';
import '../../../data/repositories/vsmov_repository.dart';

/// Giữ đồng bộ với Khám phá — ít ảnh mỗi lần tải hơn để Web mượt hơn.
const int _searchPageSize = 12;

/// Màn **Tìm kiếm**: từ khóa + lọc năm / thể loại / quốc gia + phân trang (API VSMOV).
class MovieSearchController extends ChangeNotifier {
  MovieSearchController(this._repo) {
    _bootstrap();
  }

  final VsmovRepository _repo;

  bool loadingMeta = true;
  List<VsmovFilterOption> categories = [];
  List<VsmovFilterOption> countries = [];

  String keyword = '';
  /// Thể loại (slug). Khi không có từ khóa: dùng cho API `the-loai`. Khi có từ khóa: lọc client.
  String? categorySlug;
  /// Quốc gia (slug). Tương tự `categorySlug`.
  String? countrySlug;
  /// `null` = mọi năm; `-1` = trước 2020; còn lại là năm cụ thể.
  int? yearFilter;

  bool loading = false;
  bool loadingMore = false;
  String? error;

  List<VsmovMovieItem> _items = [];
  VsmovPagination? pagination;
  int _page = 1;

  List<VsmovMovieItem> get rawItems => List.unmodifiable(_items);

  /// Sau lọc năm + lọc thể loại/quốc gia khi đang dùng `tim-kiem`.
  List<VsmovMovieItem> get displayedItems {
    var list = List<VsmovMovieItem>.from(_items);
    final kw = keyword.trim();
    if (kw.length >= 2 && categorySlug != null && categorySlug!.isNotEmpty) {
      list = list.where((e) => e.categorySlugs.contains(categorySlug!)).toList();
    }
    if (kw.length >= 2 && countrySlug != null && countrySlug!.isNotEmpty) {
      list = list.where((e) => e.countrySlug != null && e.countrySlug == countrySlug).toList();
    }
    if (yearFilter != null) {
      if (yearFilter == -1) {
        list = list.where((e) => e.year > 0 && e.year < 2020).toList();
      } else {
        list = list.where((e) => e.year == yearFilter).toList();
      }
    }
    return list;
  }

  bool get _needsClientFilterNote {
    final kw = keyword.trim();
    final yf = yearFilter != null;
    final cf = kw.length >= 2 &&
        ((categorySlug != null && categorySlug!.isNotEmpty) || (countrySlug != null && countrySlug!.isNotEmpty));
    return yf || cf;
  }

  String get resultsSummary {
    final shown = displayedItems.length;
    final total = pagination?.totalItems;
    if (_needsClientFilterNote) {
      return 'Hiển thị $shown phim phù hợp';
    }
    if (total != null && total > 0) {
      return 'Tìm thấy $total kết quả';
    }
    return 'Tìm thấy $shown kết quả';
  }

  bool get hasMore =>
      pagination != null && _page < pagination!.totalPages && !loading && !loadingMore;

  Future<void> _bootstrap() async {
    try {
      categories = await _repo.fetchCategories();
      countries = await _repo.fetchCountries();
    } catch (_) {
      /* meta phụ */
    }
    loadingMeta = false;
    notifyListeners();
    await refresh();
  }

  Future<void> refresh() async {
    _page = 1;
    await _fetch(reset: true);
  }

  Future<void> loadMore() async {
    if (!hasMore) return;
    _page++;
    await _fetch(reset: false);
  }

  Future<void> search(String q) async {
    keyword = q.trim();
    if (keyword.isNotEmpty && keyword.length < 2) {
      error = 'Nhập tối thiểu 2 ký tự.';
      notifyListeners();
      return;
    }
    error = null;
    await refresh();
  }

  Future<void> applyFilters() async {
    await refresh();
  }

  Future<void> setCategoryFilter(String? slug) async {
    categorySlug = slug;
    notifyListeners();
    if (keyword.trim().length >= 2) return;
    await refresh();
  }

  Future<void> setCountryFilter(String? slug) async {
    countrySlug = slug;
    notifyListeners();
    if (keyword.trim().length >= 2) return;
    await refresh();
  }

  void setYearFilter(int? value) {
    yearFilter = value;
    notifyListeners();
  }

  Future<void> _fetch({required bool reset}) async {
    if (reset) {
      loading = true;
    } else {
      loadingMore = true;
    }
    error = null;
    notifyListeners();
    try {
      final kw = keyword.trim();
      final VsmovListResult r;
      if (kw.length >= 2) {
        r = await _repo.search(kw, page: _page, limit: _searchPageSize);
      } else if (categorySlug != null && categorySlug!.isNotEmpty) {
        r = await _repo.fetchByCategory(categorySlug!, page: _page, limit: _searchPageSize);
      } else if (countrySlug != null && countrySlug!.isNotEmpty) {
        r = await _repo.fetchByCountry(countrySlug!, page: _page, limit: _searchPageSize);
      } else {
        r = await _repo.fetchMovieList(page: _page, limit: _searchPageSize);
      }
      final items = r.items;
      pagination = r.pagination;
      if (reset) {
        _items = items;
      } else {
        _items.addAll(items);
      }
    } catch (e) {
      error = e.toString();
      if (!reset) _page--;
    }
    loading = false;
    loadingMore = false;
    notifyListeners();
  }
}
