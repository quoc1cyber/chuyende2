import '../models/vsmov_filter_option.dart';
import '../models/vsmov_movie_detail.dart';
import '../models/vsmov_movie_item.dart';
import '../models/vsmov_pagination.dart';

/// Dùng với [compute] — phải là hàm top-level.
List<VsmovMovieItem> isolateParseMovieItems(Map<String, dynamic> json) {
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

VsmovPagination? isolateParsePagination(Map<String, dynamic> json) {
  if (json['pagination'] is Map<String, dynamic>) {
    return VsmovPagination.tryParse(json['pagination'] as Map<String, dynamic>);
  }
  final d = json['data'];
  if (d is Map<String, dynamic> && d['pagination'] is Map<String, dynamic>) {
    return VsmovPagination.tryParse(d['pagination'] as Map<String, dynamic>);
  }
  return null;
}

List<VsmovFilterOption> isolateParseFilterOptions(Map<String, dynamic> json) {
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

/// `arg` phải là Map: `movie` (Map), `episodes` (List?).
VsmovMovieDetail isolateParseMovieDetail(Map<String, dynamic> arg) {
  final m = arg['movie'] as Map<String, dynamic>;
  final eps = arg['episodes'];
  return VsmovMovieDetail.fromJson(m, eps is List ? eps : null);
}
