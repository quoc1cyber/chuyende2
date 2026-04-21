import '../../core/utils/vsmov_media_url.dart';

String _firstNonEmptyStr(Map<String, dynamic> json, List<String> keys) {
  for (final k in keys) {
    final v = json[k];
    if (v == null) continue;
    final s = v.toString().trim();
    if (s.isNotEmpty) return s;
  }
  return '';
}

String? _firstNonEmptyStrOrNull(Map<String, dynamic> json, List<String> keys) {
  final s = _firstNonEmptyStr(json, keys);
  return s.isEmpty ? null : s;
}

/// Điểm đánh giá: ưu tiên khối [tmdb] rồi nhiều alias ở root.
String? _parseVoteAverage(Map<String, dynamic> json) {
  final tmdb = json['tmdb'];
  if (tmdb is Map<String, dynamic>) {
    for (final k in ['vote_average', 'voteAverage', 'imdb_rating']) {
      final v = tmdb[k];
      if (v != null && v.toString().trim().isNotEmpty) return v.toString().trim();
    }
  }
  final root = _firstNonEmptyStrOrNull(json, [
    'vote_average',
    'voteAverage',
    'imdb_rating',
    'rating',
    'rating_average',
    'point',
    'score',
    'stars',
  ]);
  return root;
}

({String? name, String? slug})? _parseCountry(dynamic co) {
  if (co == null) return null;
  if (co is Map<String, dynamic>) {
    final n = co['name']?.toString().trim();
    if (n != null && n.isNotEmpty) {
      return (name: n, slug: co['slug']?.toString());
    }
  }
  if (co is List) {
    for (final e in co) {
      if (e is Map<String, dynamic>) {
        final n = e['name']?.toString().trim();
        if (n != null && n.isNotEmpty) {
          return (name: n, slug: e['slug']?.toString());
        }
      }
    }
  }
  if (co is String && co.trim().isNotEmpty) {
    return (name: co.trim(), slug: null);
  }
  return null;
}

void _parseCategories(Map<String, dynamic> json, List<String> names, List<String> slugs) {
  final c = json['category'] ?? json['categories'] ?? json['the_loai'] ?? json['genres'] ?? json['genre'];
  if (c is! List) return;
  for (final e in c) {
    if (e is Map<String, dynamic>) {
      final n = e['name']?.toString().trim();
      final s = e['slug']?.toString().trim();
      if (n != null && n.isNotEmpty) names.add(n);
      if (s != null && s.isNotEmpty) slugs.add(s);
    } else if (e is String && e.trim().isNotEmpty) {
      names.add(e.trim());
    }
  }
}

/// Phần tử trong danh sách phim (trang chủ, lọc, tìm kiếm).
class VsmovMovieItem {
  const VsmovMovieItem({
    required this.id,
    required this.name,
    required this.originName,
    required this.slug,
    required this.posterUrl,
    required this.thumbUrl,
    required this.year,
    this.voteAverage,
    this.quality,
    this.categoryNames = const [],
    this.categorySlugs = const [],
    this.countryName,
    this.countrySlug,
    this.time,
    this.backdropUrl = '',
  });

  final int id;
  final String name;
  final String originName;
  final String slug;
  final String posterUrl;
  final String thumbUrl;
  final int year;
  final String? voteAverage;
  /// Chất lượng (HD, Full HD, …) — nếu API trả trong list.
  final String? quality;
  final List<String> categoryNames;
  final List<String> categorySlugs;
  final String? countryName;
  final String? countrySlug;
  /// Thời lượng (ví dụ `124 phút` hoặc `124`) — nếu API có trong list.
  final String? time;
  /// Ảnh nền hero (backdrop / cover).
  final String backdropUrl;

  /// Poster dọc hiển thị thẻ — VSMOV thường đặt file tên `poster_` trong `thumb_url`.
  String get displayPoster {
    final tu = thumbUrl;
    final pu = posterUrl;
    if (tu.contains('poster_')) return resolveVsmovMediaUrl(tu);
    if (pu.contains('poster_')) return resolveVsmovMediaUrl(pu);
    if (tu.isNotEmpty) return resolveVsmovMediaUrl(tu);
    return resolveVsmovMediaUrl(pu);
  }

  /// Hero: backdrop / fanart, không có thì poster lớn.
  String get displayBackdrop {
    if (backdropUrl.trim().isNotEmpty) return resolveVsmovMediaUrl(backdropUrl);
    final tu = thumbUrl;
    final pu = posterUrl;
    if (tu.contains('poster_')) return resolveVsmovMediaUrl(tu);
    if (pu.contains('poster_')) return resolveVsmovMediaUrl(pu);
    return displayPoster;
  }

  factory VsmovMovieItem.fromJson(Map<String, dynamic> json) {
    final vote = _parseVoteAverage(json);

    final names = <String>[];
    final slugs = <String>[];
    _parseCategories(json, names, slugs);

    final countryRaw = json['country'] ?? json['countries'] ?? json['nation'] ?? json['quoc_gia'];
    final cinfo = _parseCountry(countryRaw);

    final posterRaw = _firstNonEmptyStr(json, [
      'poster_url',
      'poster',
      'image',
      'cover',
      'hinh_anh',
      'thumbnail_url',
    ]);
    final thumbRaw = _firstNonEmptyStr(json, [
      'thumb_url',
      'thumb',
      'thumbnail',
    ]);
    final backdropRaw = _firstNonEmptyStr(json, [
      'backdrop_url',
      'cover_url',
      'banner_url',
      'fanart',
      'background',
      'backdrop',
    ]);

    final yearVal = json['year'] ?? json['release_year'];
    final year = yearVal is int ? yearVal : int.tryParse('$yearVal') ?? 0;

    final timeStr = _firstNonEmptyStrOrNull(json, [
      'time',
      'duration',
      'runtime',
      'episode_time',
      'length',
    ]);

    final qualityStr = _firstNonEmptyStrOrNull(json, [
      'quality',
      'video_quality',
      'resolution',
      'video',
    ]);

    return VsmovMovieItem(
      id: json['_id'] is int ? json['_id'] as int : int.tryParse('${json['_id']}') ?? 0,
      name: _firstNonEmptyStr(json, ['name', 'title', 'ten']),
      originName: _firstNonEmptyStr(json, ['origin_name', 'originName', 'original_name', 'original_title', 'english_name']),
      slug: _firstNonEmptyStr(json, ['slug', 'id_slug']),
      posterUrl: resolveVsmovMediaUrl(posterRaw.isNotEmpty ? posterRaw : null),
      thumbUrl: resolveVsmovMediaUrl(thumbRaw.isNotEmpty ? thumbRaw : null),
      year: year,
      voteAverage: vote,
      quality: qualityStr,
      categoryNames: names,
      categorySlugs: slugs,
      countryName: cinfo?.name,
      countrySlug: cinfo?.slug,
      time: timeStr,
      backdropUrl: resolveVsmovMediaUrl(backdropRaw.isNotEmpty ? backdropRaw : null),
    );
  }
}
