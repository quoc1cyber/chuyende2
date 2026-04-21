import '../constants/api_constants.dart';

/// Chuẩn hóa URL ảnh/poster từ API (tương đối `/storage/...`, `/uploads/...`, hoặc `storage/...`).
String resolveVsmovMediaUrl(String? raw) {
  if (raw == null) return '';
  var t = raw.trim();
  if (t.isEmpty) return '';
  if (t.startsWith('//')) return 'https:$t';
  if (t.startsWith('http://') || t.startsWith('https://')) return t;
  final base = ApiConstants.vsmovBase.replaceAll(RegExp(r'/$'), '');
  if (t.startsWith('/')) return '$base$t';
  // `storage/...`, `uploads/...` không có / đầu — nối base (vd. vsmov.com/storage/...)
  return '$base/$t';
}

/// Avatar diễn viên: `/uploads/...` → domain VSMOV; `/xx` dạng TMDB → image.tmdb.org.
String? resolveActorAvatarUrl(String? raw) {
  if (raw == null) return null;
  final t = raw.trim();
  if (t.isEmpty) return null;
  if (t.startsWith('//')) return 'https:$t';
  if (t.startsWith('http://') || t.startsWith('https://')) return t;
  if (t.startsWith('/uploads') || t.startsWith('/static')) {
    return resolveVsmovMediaUrl(t);
  }
  if (t.startsWith('/')) {
    return 'https://image.tmdb.org/t/p/w300$t';
  }
  return resolveVsmovMediaUrl(t);
}
