/// Chuẩn hóa URL ảnh cho Web (tránh mixed content https trang + http ảnh).
String normalizeNetworkImageUrl(String raw) {
  var t = raw.trim();
  if (t.isEmpty) return t;
  if (t.startsWith('//')) return 'https:$t';
  if (t.startsWith('http://')) {
    return 'https://${t.substring(7)}';
  }
  return t;
}

/// Header bổ sung cho [CachedNetworkImage] (mobile/desktop). Trên Web không dùng (tránh CORS).
Map<String, String>? webImageRequestHeaders(String normalizedUrl) {
  final u = normalizedUrl.toLowerCase();
  if (u.contains('vsmov.com') || u.contains('streamvsmov.com')) {
    return {
      'Referer': 'https://vsmov.com/',
      'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
    };
  }
  if (u.contains('image.tmdb.org') || u.contains('themoviedb.org')) {
    return {
      'Referer': 'https://www.themoviedb.org/',
      'Accept': 'image/*,*/*;q=0.8',
    };
  }
  return null;
}
