import '../../core/utils/vsmov_media_url.dart';

/// Diễn viên gắn với phim (API có thể trả chuỗi hoặc object có tên/ảnh).
class VsmovActorCredit {
  const VsmovActorCredit({
    required this.name,
    this.avatarUrl,
    this.character,
  });

  final String name;
  final String? avatarUrl;
  /// Vai diễn (nếu API trả `character` / `role`).
  final String? character;

  static VsmovActorCredit parse(dynamic e) {
    if (e is Map<String, dynamic>) {
      var name = (e['name'] ??
              e['title'] ??
              e['actor_name'] ??
              e['ten'] ??
              e['star'] ??
              e['performer'] ??
              e['artist'] ??
              e['full_name'])
          .toString()
          .trim();
      if (name.isEmpty) {
        final nested = e['person'] ?? e['actor'] ?? e['data'];
        if (nested is Map<String, dynamic>) {
          name = (nested['name'] ?? nested['title'] ?? nested['full_name'] ?? '').toString().trim();
        }
      }
      final role = e['character']?.toString() ??
          e['role']?.toString() ??
          e['cast']?.toString() ??
          e['as_character']?.toString() ??
          e['vai_dien']?.toString() ??
          e['playing']?.toString() ??
          e['character_name']?.toString() ??
          e['as']?.toString();
      final url = e['avatar_url']?.toString() ??
          e['thumb_url']?.toString() ??
          e['image']?.toString() ??
          e['photo']?.toString() ??
          e['hinh_anh']?.toString() ??
          e['profile_path']?.toString() ??
          e['avatar']?.toString() ??
          e['url']?.toString();
      final cleanUrl = resolveActorAvatarUrl(url);
      return VsmovActorCredit(
        name: name.isNotEmpty ? name : '—',
        avatarUrl: cleanUrl,
        character: role != null && role.trim().isNotEmpty ? role.trim() : null,
      );
    }
    final s = e.toString().trim();
    return VsmovActorCredit(name: s.isNotEmpty ? s : '—');
  }
}
