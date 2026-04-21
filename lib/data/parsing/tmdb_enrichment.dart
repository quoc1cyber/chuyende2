import '../models/vsmov_actor_credit.dart';

/// Dữ liệu làm giàu từ TMDB. [castOverride] chỉ khi có ít nhất một diễn viên từ `credits.cast`;
/// nếu `null` thì giữ nguyên dàn diễn viên từ VSMOV (thường chỉ là tên).
class TmdbEnrichment {
  const TmdbEnrichment({
    this.castOverride,
    this.productionCountriesLine,
    this.certification,
  });

  /// Thay thế toàn bộ [VsmovMovieDetail.actors] khi khác `null`.
  final List<VsmovActorCredit>? castOverride;
  final String? productionCountriesLine;
  /// Nhãn độ tuổi (vd. T16, PG-13) khi có từ TMDB.
  final String? certification;
}

const int _maxCast = 30;

/// Parse phản hồi `/movie/{id}` hoặc `/tv/{id}` có `append_to_response=credits,...`.
///
/// Trước đây hàm trả `null` khi không có `cast` → mất luôn nhãn tuổi và quốc gia từ TMDB.
TmdbEnrichment parseTmdbDetailForEnrichment(Map<String, dynamic> root, {required bool isTv}) {
  List<VsmovActorCredit>? castOverride;
  final credits = root['credits'];
  if (credits is Map<String, dynamic>) {
    final cast = credits['cast'];
    if (cast is List && cast.isNotEmpty) {
      final actors = <VsmovActorCredit>[];
      for (final e in cast) {
        if (e is! Map<String, dynamic>) continue;
        final name = (e['name'] ?? e['original_name'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        final character = e['character']?.toString().trim();
        final path = e['profile_path']?.toString().trim();
        String? avatar;
        if (path != null && path.isNotEmpty) {
          avatar = path.startsWith('http') ? path : 'https://image.tmdb.org/t/p/w185$path';
        }
        actors.add(
          VsmovActorCredit(
            name: name,
            avatarUrl: avatar,
            character: character != null && character.isNotEmpty ? character : null,
          ),
        );
        if (actors.length >= _maxCast) break;
      }
      if (actors.isNotEmpty) castOverride = actors;
    }
  }

  final countries = _parseCountriesLine(root, isTv: isTv);
  final cert = isTv ? _pickTvContentRating(root) : _pickMovieCertification(root);

  return TmdbEnrichment(
    castOverride: castOverride,
    productionCountriesLine: countries,
    certification: cert,
  );
}

String? _parseCountriesLine(Map<String, dynamic> root, {required bool isTv}) {
  final pc = root['production_countries'];
  if (pc is List && pc.isNotEmpty) {
    final names = <String>[];
    for (final e in pc) {
      if (e is Map<String, dynamic>) {
        final n = e['name']?.toString().trim();
        if (n != null && n.isNotEmpty) names.add(n);
      }
    }
    if (names.isNotEmpty) return names.join(', ');
  }
  if (isTv) {
    final oc = root['origin_country'];
    if (oc is List && oc.isNotEmpty) {
      return oc.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).join(', ');
    }
  }
  return null;
}

String? _certFromReleaseRegion(List<dynamic> results, String iso) {
  for (final r in results) {
    if (r is! Map<String, dynamic>) continue;
    if (r['iso_3166_1']?.toString() != iso) continue;
    final dates = r['release_dates'];
    if (dates is! List) continue;
    for (final d in dates) {
      if (d is Map<String, dynamic>) {
        final c = d['certification']?.toString().trim();
        if (c != null && c.isNotEmpty) return c;
      }
    }
  }
  return null;
}

String? _pickMovieCertification(Map<String, dynamic> root) {
  final rd = root['release_dates'];
  if (rd is! Map<String, dynamic>) return null;
  final results = rd['results'];
  if (results is! List) return null;
  // Ưu tiên VN → US → bất kỳ quốc gia nào có certification.
  return _certFromReleaseRegion(results, 'VN') ??
      _certFromReleaseRegion(results, 'US') ??
      _certFromReleaseRegionAny(results);
}

String? _certFromReleaseRegionAny(List<dynamic> results) {
  for (final r in results) {
    if (r is! Map<String, dynamic>) continue;
    final dates = r['release_dates'];
    if (dates is! List) continue;
    for (final d in dates) {
      if (d is Map<String, dynamic>) {
        final c = d['certification']?.toString().trim();
        if (c != null && c.isNotEmpty) return c;
      }
    }
  }
  return null;
}

String? _pickTvContentRating(Map<String, dynamic> root) {
  final cr = root['content_ratings'];
  if (cr is! Map<String, dynamic>) return null;
  final results = cr['results'];
  if (results is! List) return null;
  for (final code in ['VN', 'US']) {
    for (final r in results) {
      if (r is Map<String, dynamic>) {
        if (r['iso_3166_1']?.toString() == code) {
          final rating = r['rating']?.toString().trim();
          if (rating != null && rating.isNotEmpty) return rating;
        }
      }
    }
  }
  for (final r in results) {
    if (r is Map<String, dynamic>) {
      final rating = r['rating']?.toString().trim();
      if (rating != null && rating.isNotEmpty) return rating;
    }
  }
  return null;
}
