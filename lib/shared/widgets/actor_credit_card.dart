import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/vsmov_actor_credit.dart';
import '../../data/models/vsmov_movie_detail.dart';
import 'app_cached_image.dart';

/// Thẻ diễn viên (avatar tròn, tag thể loại phim, tác phẩm nổi bật) — Stitch `danh_s_ch_di_n_vi_n`.
class ActorCreditCard extends StatelessWidget {
  const ActorCreditCard({
    super.key,
    required this.credit,
    required this.tagCategories,
    required this.featuredWorksLine,
  });

  final VsmovActorCredit credit;
  /// Tối đa 2 thể loại (từ phim), hiển thị dạng chip.
  final List<VsmovCategoryRef> tagCategories;
  final String featuredWorksLine;

  static String _initials(String name) {
    final p = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (p.isEmpty) return '?';
    if (p.length == 1) return p[0].substring(0, 1).toUpperCase();
    return '${p[0][0]}${p[p.length - 1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final tags = tagCategories.take(2).toList();
    final url = credit.avatarUrl?.trim() ?? '';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 200,
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 208,
                height: 208,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.primary.withValues(alpha: 0.12), width: 2),
                ),
              ),
              Container(
                width: 196,
                height: 196,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.08),
                      blurRadius: 32,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: url.isNotEmpty
                      ? AppCachedImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          width: 196,
                          height: 196,
                          memCacheWidth: 400,
                          error: _AvatarFallback(initials: _initials(credit.name)),
                        )
                      : _AvatarFallback(initials: _initials(credit.name)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          credit.name,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 22,
              ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: tags
              .map(
                (c) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0x33FEB68E),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    c.name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        if (tags.isEmpty) const SizedBox(height: 8),
        const SizedBox(height: 12),
        Text(
          'Tác phẩm nổi bật',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
            color: AppTheme.onSurface.withValues(alpha: 0.38),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          featuredWorksLine,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.45,
            color: AppTheme.onSurface.withValues(alpha: 0.78),
          ),
        ),
      ],
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.surfaceContainer,
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.w900,
            color: AppTheme.primary.withValues(alpha: 0.45),
          ),
        ),
      ),
    );
  }
}
