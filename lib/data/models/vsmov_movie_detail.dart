import '../parsing/tmdb_enrichment.dart';
import 'vsmov_actor_credit.dart';
import 'vsmov_movie_item.dart';

String _pickMovieContent(Map<String, dynamic> movie) {
  for (final k in [
    'content',
    'description',
    'overview',
    'plot',
    'summary',
    'noidung',
    'tom_tat',
    'body',
    'synopsis',
    'story',
    'chi_tiet',
    'noi_dung',
  ]) {
    final v = movie[k]?.toString();
    if (v != null && v.trim().isNotEmpty) return v.trim();
  }
  return '';
}

List<VsmovActorCredit> _parseActors(Map<String, dynamic> movie) {
  const keys = [
    'actors',
    'actor',
    'casts',
    'cast',
    'actor_list',
    'stars',
    'dien_vien',
    'performers',
  ];
  final out = <VsmovActorCredit>[];
  final seen = <String>{};
  for (final key in keys) {
    final a = movie[key];
    if (a is! List || a.isEmpty) continue;
    for (final e in a) {
      final c = VsmovActorCredit.parse(e);
      final k = c.name.trim().toLowerCase();
      if (k.isEmpty || k == '—') continue;
      if (seen.contains(k)) continue;
      seen.add(k);
      out.add(c);
    }
  }
  return out;
}

List<String> _parseDirectorList(Map<String, dynamic> movie) {
  final dirs = <String>[];
  final d = movie['director'] ?? movie['directors'] ?? movie['dao_dien'];
  if (d is List) {
    dirs.addAll(d.map((e) => e.toString().trim()).where((s) => s.isNotEmpty));
  } else if (d is String && d.trim().isNotEmpty) {
    dirs.addAll(
      d.split(RegExp(r'[,;/|]')).map((s) => s.trim()).where((s) => s.isNotEmpty),
    );
  }
  return dirs;
}

bool _looksLikeVoteScore(String s) {
  final t = s.trim().replaceAll(',', '.');
  return double.tryParse(t) != null;
}

String? _pickAgeRating(Map<String, dynamic> movie) {
  for (final k in [
    'rated',
    'age_rating',
    'classification',
    'certification',
    'minimum_age',
    'pg_rating',
    'content_rating',
    'label',
    'rating_level',
    'pg',
    'age',
    'restriction',
    'age_limit',
    'censorship',
    'nhan',
    'nhan_tuoi',
  ]) {
    final v = movie[k]?.toString().trim();
    if (v == null || v.isEmpty || v.toLowerCase() == 'null') continue;
    if (_looksLikeVoteScore(v)) continue;
    return v;
  }
  final tmdb = movie['tmdb'];
  if (tmdb is Map<String, dynamic>) {
    for (final k in ['certification', 'content_rating']) {
      final v = tmdb[k]?.toString().trim();
      if (v != null && v.isNotEmpty && !_looksLikeVoteScore(v)) return v;
    }
  }
  return null;
}

String _pickEpisodeCurrent(Map<String, dynamic> movie) {
  for (final k in ['episode_current', 'episode', 'current_episode', 'ep_current', 'so_tap']) {
    final v = movie[k]?.toString().trim();
    if (v != null && v.isNotEmpty) return v;
  }
  return '';
}

String _pickEpisodeTotal(Map<String, dynamic> movie) {
  for (final k in ['episode_total', 'episodes_total', 'total_episodes', 'so_tap_tong']) {
    final v = movie[k]?.toString().trim();
    if (v != null && v.isNotEmpty) return v;
  }
  return '';
}

String _pickLang(Map<String, dynamic> movie) {
  for (final k in ['lang', 'language', 'subtitle', 'sub', 'audio_lang']) {
    final v = movie[k]?.toString().trim();
    if (v != null && v.isNotEmpty) return v;
  }
  return '';
}

String _pickTime(Map<String, dynamic> movie) {
  for (final k in ['time', 'duration', 'runtime', 'length']) {
    final v = movie[k]?.toString().trim();
    if (v != null && v.isNotEmpty) return v;
  }
  return '';
}

class VsmovCategoryRef {
  const VsmovCategoryRef({required this.id, required this.name, required this.slug});

  final int id;
  final String name;
  final String slug;

  factory VsmovCategoryRef.fromJson(Map<String, dynamic> json) {
    return VsmovCategoryRef(
      id: json['id'] is int ? json['id'] as int : int.tryParse('${json['id']}') ?? 0,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
    );
  }
}

class VsmovEpisodeLink {
  const VsmovEpisodeLink({
    required this.name,
    required this.linkEmbed,
  });

  final String name;
  final String linkEmbed;

  factory VsmovEpisodeLink.fromJson(Map<String, dynamic> json) {
    return VsmovEpisodeLink(
      name: json['name']?.toString() ?? '',
      linkEmbed: json['link_embed']?.toString() ??
          json['link']?.toString() ??
          json['embed']?.toString() ??
          '',
    );
  }
}

class VsmovMovieDetail {
  const VsmovMovieDetail({
    required this.raw,
    required this.item,
    required this.content,
    required this.type,
    required this.status,
    required this.time,
    required this.episodeCurrent,
    required this.episodeTotal,
    required this.quality,
    required this.lang,
    required this.actors,
    required this.director,
    required this.category,
    required this.embedLinks,
    this.ageRating,
    this.tmdbCountriesLine,
  });

  final Map<String, dynamic> raw;
  final VsmovMovieItem item;
  final String content;
  final String type;
  final String status;
  final String time;
  final String episodeCurrent;
  final String episodeTotal;
  final String quality;
  final String lang;
  final List<VsmovActorCredit> actors;
  final List<String> director;
  final List<VsmovCategoryRef> category;
  final List<VsmovEpisodeLink> embedLinks;
  /// Độ tuổi / nhãn (T16, K, …) nếu API có.
  final String? ageRating;
  /// Quốc gia sản xuất từ TMDB (khi làm giàu có [TmdbEnrichment]).
  final String? tmdbCountriesLine;

  /// Gộp dữ liệu TMDB (ảnh diễn viên, vai, quốc gia, nhãn tuổi) sau khi gọi api.themoviedb.org.
  /// [TmdbEnrichment.castOverride] chỉ thay dàn diễn viên khi TMDB trả được `credits.cast`.
  VsmovMovieDetail applyTmdbEnrichment(TmdbEnrichment e) {
    final vsmovAge = ageRating?.trim();
    return VsmovMovieDetail(
      raw: raw,
      item: item,
      content: content,
      type: type,
      status: status,
      time: time,
      episodeCurrent: episodeCurrent,
      episodeTotal: episodeTotal,
      quality: quality,
      lang: lang,
      actors: e.castOverride ?? actors,
      director: director,
      category: category,
      embedLinks: embedLinks,
      ageRating: (vsmovAge != null && vsmovAge.isNotEmpty) ? vsmovAge : e.certification,
      tmdbCountriesLine: e.productionCountriesLine ?? tmdbCountriesLine,
    );
  }

  factory VsmovMovieDetail.fromJson(Map<String, dynamic> movie, List<dynamic>? episodes) {
    final item = VsmovMovieItem.fromJson(movie);
    final cats = <VsmovCategoryRef>[];
    final c = movie['category'] ?? movie['categories'] ?? movie['the_loai'];
    if (c is List) {
      for (final e in c) {
        if (e is Map<String, dynamic>) cats.add(VsmovCategoryRef.fromJson(e));
      }
    }
    final actors = _parseActors(movie);
    final dirs = _parseDirectorList(movie);
    final links = <VsmovEpisodeLink>[];
    void addFromEpisodeMap(Map<String, dynamic> ep) {
      final name = ep['name']?.toString();
      final embed = ep['link_embed']?.toString() ?? ep['link']?.toString() ?? ep['embed']?.toString();
      if ((name != null && name.isNotEmpty) || (embed != null && embed.isNotEmpty)) {
        links.add(VsmovEpisodeLink.fromJson(ep));
      }
    }

    if (episodes is List) {
      for (final block in episodes) {
        if (block is! Map<String, dynamic>) continue;
        final data = block['server_data'];
        var fromServer = false;
        if (data is List) {
          for (final ep in data) {
            if (ep is Map<String, dynamic>) {
              addFromEpisodeMap(ep);
              fromServer = true;
            }
          }
        }
        if (!fromServer) {
          if (block['link_embed'] != null || block['link'] != null || block['embed'] != null) {
            addFromEpisodeMap(block);
          }
        }
      }
    }
    final epAlt = movie['episodes'] ?? movie['episode_list'];
    if (links.isEmpty && epAlt is List) {
      for (final ep in epAlt) {
        if (ep is Map<String, dynamic>) addFromEpisodeMap(ep);
      }
    }

    final statusStr = movie['status']?.toString().trim() ?? '';

    return VsmovMovieDetail(
      raw: movie,
      item: item,
      content: _pickMovieContent(movie),
      type: movie['type']?.toString() ?? '',
      status: statusStr,
      time: item.time ?? _pickTime(movie),
      episodeCurrent: _pickEpisodeCurrent(movie),
      episodeTotal: _pickEpisodeTotal(movie),
      quality: item.quality ?? (movie['quality']?.toString().trim() ?? ''),
      lang: _pickLang(movie),
      actors: actors,
      director: dirs,
      category: cats,
      embedLinks: links,
      ageRating: _pickAgeRating(movie),
      tmdbCountriesLine: null,
    );
  }
}
