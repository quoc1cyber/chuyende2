import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/vsmov_movie_item.dart';
import 'app_cached_image.dart';

/// Thẻ phim lưới tìm kiếm: poster + gradient + badge chất lượng/năm + tên + thể loại (theo Stitch).
class SearchMovieCard extends StatelessWidget {
  const SearchMovieCard({super.key, required this.item, this.onTap});

  final VsmovMovieItem item;
  final VoidCallback? onTap;

  static bool _accentLeftBadge(String label) {
    final u = label.toUpperCase();
    return u.contains('4K') || u.contains('PREMIUM') || u == 'G' || u.contains('2160');
  }

  static String _leftLabel(VsmovMovieItem item) {
    final q = (item.quality ?? '').trim();
    if (q.isEmpty) return 'HD';
    if (q.length <= 10) return q.toUpperCase();
    return q.substring(0, 10).trim();
  }

  static String _genreLine(VsmovMovieItem item) {
    if (item.categoryNames.isNotEmpty) {
      return item.categoryNames.map(_titleCaseWord).join(', ');
    }
    return item.originName.isNotEmpty ? item.originName : '';
  }

  static String _titleCaseWord(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final url = item.displayPoster;
    final left = _leftLabel(item);
    final accent = _accentLeftBadge(left);
    final yearStr = item.year > 0 ? '${item.year}' : '—';
    final genres = _genreLine(item);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
                if (url.isNotEmpty)
                  AppCachedImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    memCacheWidth: 360,
                    error: ColoredBox(
                      color: AppTheme.surfaceContainer,
                      child: Icon(Icons.movie_outlined, size: 48, color: Colors.grey.shade400),
                    ),
                  )
                else
                  ColoredBox(color: AppTheme.surfaceContainer),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          const Color(0xE61B1C1C),
                          const Color(0x661B1C1C),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.4, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            _Badge(
                              text: left,
                              accent: accent,
                            ),
                            const SizedBox(width: 8),
                            _Badge(
                              text: yearStr,
                              accent: false,
                              muted: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        if (genres.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            genres,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.accent, this.muted = false});

  final String text;
  final bool accent;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final bg = accent
        ? AppTheme.primaryContainer
        : muted
            ? Colors.white.withValues(alpha: 0.22)
            : Colors.white.withValues(alpha: 0.22);
    final fg = accent ? const Color(0xFF643800) : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}
