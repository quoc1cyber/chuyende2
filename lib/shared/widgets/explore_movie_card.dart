import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/vsmov_movie_item.dart';
import 'app_cached_image.dart';

/// Thẻ phim lưới Khám phá: poster + meta (thể loại • năm) + chất lượng + thời lượng (theo Stitch `danh_s_ch_phim`).
class ExploreMovieCard extends StatefulWidget {
  const ExploreMovieCard({super.key, required this.item, required this.onOpen, this.onPrefetch});

  final VsmovMovieItem item;
  final VoidCallback onOpen;
  final VoidCallback? onPrefetch;

  static String genreYearLine(VsmovMovieItem item) {
    final g = item.categoryNames.isNotEmpty ? item.categoryNames.first.toUpperCase() : 'PHIM';
    final y = item.year > 0 ? '${item.year}' : '—';
    return '$g • $y';
  }

  static String qualityLabel(VsmovMovieItem item) {
    final q = (item.quality ?? '').trim();
    if (q.isEmpty) return 'HD';
    return q.length <= 12 ? q.toUpperCase() : q.substring(0, 12).trim().toUpperCase();
  }

  static String durationLabel(VsmovMovieItem item) {
    final t = item.time?.trim();
    if (t == null || t.isEmpty) return '—';
    if (t.toLowerCase().contains('phút')) return t;
    return '$t phút';
  }

  @override
  State<ExploreMovieCard> createState() => _ExploreMovieCardState();
}

class _ExploreMovieCardState extends State<ExploreMovieCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final url = item.displayPoster;
    final meta = ExploreMovieCard.genreYearLine(item);
    final qual = ExploreMovieCard.qualityLabel(item);
    final dur = ExploreMovieCard.durationLabel(item);

    return MouseRegion(
      onEnter: (_) {
        setState(() => _hover = true);
        widget.onPrefetch?.call();
      },
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: Colors.transparent,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => widget.onPrefetch?.call(),
          child: InkWell(
          onTap: widget.onOpen,
          borderRadius: BorderRadius.circular(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.06),
                        blurRadius: 40,
                        offset: const Offset(0, 20),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                      if (url.isNotEmpty)
                        AppCachedImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          memCacheWidth: 320,
                          error: ColoredBox(
                            color: AppTheme.surfaceContainer,
                            child: Icon(Icons.movie_outlined, size: 40, color: Colors.grey.shade400),
                          ),
                        )
                      else
                        ColoredBox(color: AppTheme.surfaceContainer),
                      Positioned.fill(
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 220),
                          opacity: _hover ? 1 : 0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.82),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: AnimatedSlide(
                          duration: const Duration(milliseconds: 220),
                          offset: _hover ? Offset.zero : const Offset(0, 0.08),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 220),
                            opacity: _hover ? 1 : 0,
                            child: FilledButton.icon(
                              onPressed: widget.onOpen,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(double.infinity, 44),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Xem ngay'),
                            ),
                          ),
                        ),
                      ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: Theme.of(context).colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE4E2E1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      qual,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      dur,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.onSurface.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}
