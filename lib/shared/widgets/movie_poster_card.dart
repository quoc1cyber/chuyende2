import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/vsmov_movie_item.dart';
import 'app_cached_image.dart';

class MoviePosterCard extends StatelessWidget {
  const MoviePosterCard({
    super.key,
    required this.item,
    this.width = 140,
    this.genreLine,
    this.onTap,
    this.onPrefetch,
  });

  final VsmovMovieItem item;
  final double width;
  /// Thể loại đầu tiên (từ API chi tiết), hiển thị cùng dòng điểm đánh giá.
  final String? genreLine;
  final VoidCallback? onTap;
  /// Gọi trước khi mở chi tiết (hover / chạm) để prefetch API.
  final VoidCallback? onPrefetch;

  @override
  Widget build(BuildContext context) {
    final url = item.displayPoster;
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        child: MouseRegion(
          onEnter: (_) => onPrefetch?.call(),
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => onPrefetch?.call(),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.12),
                          blurRadius: 20,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          url.isEmpty
                              ? ColoredBox(color: AppTheme.surfaceContainer)
                              : AppCachedImage(
                                  imageUrl: url,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 400,
                                  error: ColoredBox(
                                    color: AppTheme.surfaceContainer,
                                    child: Icon(Icons.movie_outlined, color: Colors.grey.shade500, size: 40),
                                  ),
                                ),
                          Positioned(
                            left: 8,
                            top: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${item.year}',
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppTheme.onSurface,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  genreLine != null && genreLine!.isNotEmpty
                      ? '$genreLine · ★ ${item.voteAverage ?? '—'}'
                      : (item.voteAverage != null ? '★ ${item.voteAverage}' : item.originName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}
