import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/vsmov_repository.dart';
import '../../../core/layout/app_layout.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/vsmov_movie_detail.dart';
import '../../../data/models/vsmov_movie_item.dart';
import '../../../shared/widgets/app_cached_image.dart';
import '../../../shared/widgets/auth_dialog.dart';
import '../../../shared/widgets/editorial_footer.dart';
import '../../../shared/widgets/editorial_loading_skeleton.dart';
import '../../../shared/widgets/editorial_scaffold.dart';
import '../../../shared/widgets/movie_poster_card.dart';
import '../controllers/home_controller.dart';

String _plainTextFromHtml(String html, {int maxLen = 220}) {
  var s = html.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (s.length > maxLen) {
    s = '${s.substring(0, maxLen).trim()}…';
  }
  return s;
}

/// Trang chủ theo Stitch: hero, thịnh hành, mới cập nhật, CTA — ảnh & chữ từ API.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<HomeController>();

    return EditorialScaffold(
      body: c.loading
          ? const HomeScreenSkeleton()
          : c.error != null
              ? SingleChildScrollView(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(c.error!, textAlign: TextAlign.center),
                            const SizedBox(height: 16),
                            FilledButton(onPressed: () => c.load(), child: const Text('Thử lại')),
                          ],
                        ),
                      ),
                      const EditorialFooter(),
                    ],
                  ),
                )
              : c.latest.isEmpty
                  ? SingleChildScrollView(
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.cloud_off_outlined,
                                  size: 56,
                                  color: AppTheme.onSurfaceVariant.withValues(alpha: 0.45),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Không tải được danh sách phim. Kiểm tra mạng hoặc thử lại.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.85)),
                                ),
                                const SizedBox(height: 20),
                                FilledButton(onPressed: () => c.load(), child: const Text('Thử lại')),
                              ],
                            ),
                          ),
                          const EditorialFooter(),
                        ],
                      ),
                    )
                  : CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _HomeHero(featured: c.featured, detail: c.heroDetail)),
                    SliverToBoxAdapter(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final pad = AppLayout.pagePaddingForWidth(constraints.maxWidth);
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(pad.left, 8, pad.right, 0),
                                child: _SectionTitle(
                                  title: 'Phim thịnh hành',
                                  action: TextButton(
                                    onPressed: () => context.go(AppRoutes.explore),
                                    child: const Text('Xem tất cả'),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final pad = AppLayout.pagePaddingForWidth(constraints.maxWidth);
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, 8),
                                child: _HomeTrendingStrip(
                                  entries: c.trending,
                                  onPrefetchSlug: (slug) =>
                                      context.read<VsmovRepository>().prefetchMovieDetails([slug]),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: _HomeUpdatesSection(
                        title: 'Phim mới cập nhật',
                        entries: c.updates,
                        backgroundColor: AppTheme.surfaceContainer,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: _HomeUpdatesSection(
                        title: 'Phim lẻ nổi bật',
                        entries: c.updatesSingle,
                        backgroundColor: AppTheme.surface,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: _HomeUpdatesSection(
                        title: 'Phim bộ đang chiếu',
                        entries: c.updatesSeries,
                        backgroundColor: AppTheme.surfaceContainer,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final pad = AppLayout.pagePaddingForWidth(constraints.maxWidth);
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(pad.left, 32, pad.right, 48),
                                child: _HomeCtaBento(),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SliverToBoxAdapter(child: EditorialFooter()),
                  ],
                ),
    );
  }
}

/// Cùng layout lưới với [_NewUpdateTile] — ẩn nếu không có phần tử.
class _HomeUpdatesSection extends StatelessWidget {
  const _HomeUpdatesSection({
    required this.title,
    required this.entries,
    required this.backgroundColor,
  });

  final String title;
  final List<HomeUpdateEntry> entries;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    return ColoredBox(
      color: backgroundColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pad = AppLayout.pagePaddingForWidth(constraints.maxWidth);
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad.left, 40, pad.right, 48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SectionTitle(
                      title: title,
                      action: TextButton(
                        onPressed: () => context.go(AppRoutes.explore),
                        child: const Text('Xem tất cả'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    LayoutBuilder(
                      builder: (context, c2) {
                        final w = c2.maxWidth;
                        final cross = w > 1100 ? 3 : (w > 720 ? 2 : 1);
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cross,
                            crossAxisSpacing: 20,
                            mainAxisSpacing: 20,
                            mainAxisExtent: cross == 3 ? 128 : (cross == 2 ? 132 : 128),
                          ),
                          itemCount: entries.length,
                          itemBuilder: (context, i) => _NewUpdateTile(
                            entry: entries[i],
                            onPrefetch: () => context
                                .read<VsmovRepository>()
                                .prefetchMovieDetails([entries[i].item.slug]),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NewUpdateTile extends StatelessWidget {
  const _NewUpdateTile({required this.entry, this.onPrefetch});

  final HomeUpdateEntry entry;
  final VoidCallback? onPrefetch;

  @override
  Widget build(BuildContext context) {
    final item = entry.item;
    final url = item.displayPoster;
    return Material(
      color: Colors.white,
      elevation: 0,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: MouseRegion(
        onEnter: (_) => onPrefetch?.call(),
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => onPrefetch?.call(),
          child: InkWell(
            onTap: () => context.push(AppRoutes.movieDetail(item.slug)),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 100,
                      height: 100,
                      child: url.isEmpty
                          ? ColoredBox(color: AppTheme.surfaceContainer, child: Icon(Icons.movie_outlined, color: Colors.grey.shade400))
                          : AppCachedImage(
                              imageUrl: url,
                              fit: BoxFit.cover,
                              width: 100,
                              height: 100,
                              memCacheWidth: 200,
                              error: ColoredBox(
                                color: AppTheme.surfaceContainer,
                                child: Icon(Icons.broken_image_outlined, color: Colors.grey.shade400),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryContainer.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            entry.badge.toUpperCase(),
                            style: AppTheme.labelSm().copyWith(
                              color: AppTheme.primary,
                              fontSize: 10,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.2),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          entry.metaLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '★ ${entry.ratingLine}',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade800, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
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

class _HomeCtaBento extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 720;
        if (wide) {
          // Trong CustomScrollView không được để Row.stretch khi chiều cao max = vô cực.
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 3, child: _CtaPremiumCard()),
                const SizedBox(width: 20),
                Expanded(flex: 2, child: _CtaDevicesCard()),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CtaPremiumCard(),
            const SizedBox(height: 16),
            _CtaDevicesCard(),
          ],
        );
      },
    );
  }
}

class _CtaPremiumCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8C5000), Color(0xFF5C3400)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Trải nghiệm điện ảnh không giới hạn',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppTheme.primary,
            ),
            onPressed: () => showAuthDialog(context),
            child: const Text('Đăng ký ngay'),
          ),
        ],
      ),
    );
  }
}

class _CtaDevicesCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Icon(Icons.devices_rounded, size: 48, color: AppTheme.primary.withValues(alpha: 0.85)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Xem mọi lúc, mọi nơi',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Đồng bộ trên điện thoại, máy tính bảng và trình duyệt.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 8),
            Container(
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.primaryContainer,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
        action ?? const SizedBox.shrink(),
      ],
    );
  }
}

/// Thịnh hành: cuộn ngang trên điện thoại; lưới trên tablet/desktop (tránh một hàng quá dài trên laptop rộng).
class _HomeTrendingStrip extends StatelessWidget {
  const _HomeTrendingStrip({required this.entries, this.onPrefetchSlug});

  final List<HomeTrendingEntry> entries;
  final void Function(String slug)? onPrefetchSlug;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Chưa có dữ liệu thịnh hành.',
          style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.65)),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final desktop = maxW >= 880;
        if (!desktop) {
          return SizedBox(
            height: 400,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: entries.length,
              separatorBuilder: (context, index) => const SizedBox(width: 18),
              itemBuilder: (context, i) {
                final e = entries[i];
                return MoviePosterCard(
                  item: e.item,
                  width: 200,
                  genreLine: e.genreName,
                  onPrefetch: () => onPrefetchSlug?.call(e.item.slug),
                  onTap: () => context.push(AppRoutes.movieDetail(e.item.slug)),
                );
              },
            ),
          );
        }
        final cols = (maxW / 210).floor().clamp(2, 5);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 18,
            mainAxisSpacing: 18,
            childAspectRatio: 0.52,
          ),
          itemCount: entries.length,
          itemBuilder: (context, i) {
            final e = entries[i];
            return LayoutBuilder(
              builder: (context, c2) {
                return MoviePosterCard(
                  item: e.item,
                  width: c2.maxWidth,
                  genreLine: e.genreName,
                  onPrefetch: () => onPrefetchSlug?.call(e.item.slug),
                  onTap: () => context.push(AppRoutes.movieDetail(e.item.slug)),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.featured, this.detail});

  final VsmovMovieItem? featured;
  final VsmovMovieDetail? detail;

  @override
  Widget build(BuildContext context) {
    if (featured == null) return const SizedBox(height: 120);
    final m = featured!;
    final url = m.displayPoster;
    final h = MediaQuery.sizeOf(context).height;
    final w = MediaQuery.sizeOf(context).width;
    final heroH = (h * (w < 600 ? 0.42 : 0.48)).clamp(300.0, 560.0);
    final rawContent = detail?.content;
    final desc = (rawContent != null && rawContent.isNotEmpty) ? _plainTextFromHtml(rawContent) : '';

    return SizedBox(
      height: heroH,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (url.isNotEmpty)
            Positioned.fill(
              child: AppCachedImage(
                imageUrl: url,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                shimmer: true,
                error: Container(color: AppTheme.surfaceContainer),
              ),
            )
          else
            Container(color: AppTheme.surfaceContainer),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    AppTheme.surface.withValues(alpha: 0.97),
                    AppTheme.surface.withValues(alpha: 0.35),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.42, 1.0],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.08),
                    AppTheme.surface.withValues(alpha: 0.88),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: AppLayout.pagePaddingForWidth(w).left,
            right: AppLayout.pagePaddingForWidth(w).right,
            bottom: 40,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: w < 600 ? w - AppLayout.pagePaddingForWidth(w).horizontal : 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryContainer.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('TRẢI NGHIỆM', style: AppTheme.labelSm()),
                            ),
                            const SizedBox(width: 12),
                            Icon(Icons.star_rounded, size: 18, color: AppTheme.primaryContainer),
                            Text(
                              m.voteAverage != null ? '★ ${m.voteAverage} điểm' : 'Đang chiếu',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppTheme.onSurface.withValues(alpha: 0.9),
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          m.name,
                          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: AppTheme.onSurface,
                                height: 1.05,
                              ),
                        ),
                        if (desc.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            desc,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.onSurface.withValues(alpha: 0.82),
                                  height: 1.45,
                                ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            FilledButton.icon(
                              onPressed: () => context.push(AppRoutes.movieDetail(m.slug)),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Xem ngay'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => context.go(AppRoutes.explore),
                              icon: const Icon(Icons.add),
                              label: const Text('Danh sách'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
