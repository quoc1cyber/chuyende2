/// API miễn phí VSMOV — https://vsmov.com/api-document
///
/// Trên **Flutter Web**, trình duyệt chặn gọi trực tiếp (CORS). Client thử nhiều proxy công khai;
/// nếu vẫn lỗi, nên dựng proxy riêng (Cloudflare Worker) và truyền:
/// `--dart-define=VSMOV_WEB_PROXY=https://YOUR-WORKER.dev/?url=`
/// (URL đầy đủ kết thúc bằng `=` hoặc `?url=` — mã sẽ nối thêm URL API đã encode).
/// Tắt mọi proxy web: `--dart-define=VSMOV_CORS_PROXY=false`
abstract final class ApiConstants {
  static const String vsmovBase = String.fromEnvironment(
    'VSMOV_BASE',
    defaultValue: 'https://vsmov.com',
  );

  /// Proxy tùy chỉnh (ưu tiên 1). Ví dụ Worker: `https://xxx.workers.dev/?url=`
  static const String vsmovWebProxy = String.fromEnvironment(
    'VSMOV_WEB_PROXY',
    defaultValue: '',
  );

  /// Tham số query bổ sung cho `/api/danh-sach` (ví dụ `fields` nếu server hỗ trợ).
  /// Định dạng: `key1=value1&key2=value2` — [VsmovRepository] tách thành map.
  static const String vsmovListExtraQuery = String.fromEnvironment(
    'VSMOV_LIST_EXTRA_QUERY',
    defaultValue: '',
  );

  /// Khóa API TMDB (miễn phí tại https://www.themoviedb.org/settings/api) — dùng làm giàu
  /// diễn viên (ảnh + vai), quốc gia sản xuất, nhãn độ tuổi khi VSMOV chỉ trả mảng tên.
  /// Chạy: `--dart-define=TMDB_API_KEY=your_key`
  static const String tmdbApiKey = String.fromEnvironment(
    'TMDB_API_KEY',
    defaultValue: '',
  );

  /// Map query từ [vsmovListExtraQuery]; rỗng nếu không cấu hình.
  static Map<String, String> get listExtraQueryParams {
    final raw = vsmovListExtraQuery.trim();
    if (raw.isEmpty) return const {};
    final out = <String, String>{};
    for (final part in raw.split('&')) {
      final i = part.indexOf('=');
      if (i <= 0) continue;
      final k = Uri.decodeQueryComponent(part.substring(0, i).trim());
      final v = Uri.decodeQueryComponent(part.substring(i + 1).trim());
      if (k.isNotEmpty) out[k] = v;
    }
    return out;
  }
}
