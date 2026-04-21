import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/vsmov_repository.dart';
import '../../../core/layout/app_layout.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/editorial_footer.dart';
import '../../../shared/widgets/editorial_loading_skeleton.dart';
import '../../../shared/widgets/editorial_pagination_bar.dart';
import '../../../shared/widgets/editorial_scaffold.dart';
import '../../../shared/widgets/explore_movie_card.dart';
import '../controllers/explore_controller.dart';

/// Khám phá / danh sách phim — theo Stitch `danh_s_ch_phim/code.html`.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  static int _crossAxisCount(double w) {
    if (w >= 1200) return 4;
    if (w >= 880) return 3;
    if (w >= 520) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ExploreController>();
    final w = MediaQuery.sizeOf(context).width;
    final wide = w >= 1024;
    final pad = AppLayout.pagePaddingForWidth(w);
    final showExploreSkeleton = c.loadingMeta || (c.loadingList && c.items.isEmpty);

    return EditorialScaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad.left, 8, pad.right, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (wide && !showExploreSkeleton) _ExploreSidebar(c: c),
                Expanded(
                  child: CustomScrollView(
                    cacheExtent: 220,
                    slivers: [
                      if (!showExploreSkeleton && !wide)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _MobileFilterTrigger(c: c),
                          ),
                        ),
                      if (!showExploreSkeleton)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: _ExploreTitleRow(c: c),
                          ),
                        ),
                      if (showExploreSkeleton)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final cols = _crossAxisCount(constraints.maxWidth);
                              return ExploreScreenSkeleton(crossAxisCount: cols);
                            },
                          ),
                        )
                      else if (c.error != null && c.items.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: Text(c.error!, textAlign: TextAlign.center)),
                        )
                      else if (!c.loadingList && c.items.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Text(
                              'Chưa có phim. Thử chọn thể loại khác hoặc tải lại sau.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.85)),
                            ),
                          ),
                        )
                      else
                        SliverLayoutBuilder(
                          builder: (context, constraints) {
                            final cols = _crossAxisCount(constraints.crossAxisExtent);
                            final narrowCol = constraints.crossAxisExtent / cols < 420;
                            final aspect = narrowCol ? 0.52 : 0.56;
                            return SliverPadding(
                              padding: const EdgeInsets.only(bottom: 8),
                              sliver: SliverGrid(
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  mainAxisSpacing: 28,
                                  crossAxisSpacing: 28,
                                  childAspectRatio: aspect,
                                ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, i) {
                                    final m = c.items[i];
                                    final repo = context.read<VsmovRepository>();
                                    return ExploreMovieCard(
                                      item: m,
                                      onPrefetch: () => repo.prefetchMovieDetails([m.slug], max: 4),
                                      onOpen: () => context.push(AppRoutes.movieDetail(m.slug)),
                                    );
                                  },
                                  childCount: c.items.length,
                                  addAutomaticKeepAlives: false,
                                  addRepaintBoundaries: true,
                                ),
                              ),
                            );
                          },
                        ),
                      if (!showExploreSkeleton && c.pagination != null && c.pagination!.totalPages > 1)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 32),
                            child: EditorialPaginationBar(
                              currentPage: c.page,
                              totalPages: c.pagination!.totalPages,
                              onPage: (p) => c.loadList(page: p),
                            ),
                          ),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 32)),
                      const SliverToBoxAdapter(child: EditorialFooter()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileFilterTrigger extends StatelessWidget {
  const _MobileFilterTrigger({required this.c});

  final ExploreController c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: OutlinedButton.icon(
        onPressed: () => _openSheet(context, c),
        icon: const Icon(Icons.tune_rounded, size: 20),
        label: const Text('Bộ lọc thể loại & quốc gia'),
      ),
    );
  }

  static void _openSheet(BuildContext context, ExploreController c) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          maxChildSize: 0.9,
          minChildSize: 0.35,
          builder: (context, scroll) {
            return SafeArea(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.all(20),
                children: [
                  Text('Thể loại', style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  ListTile(
                    title: const Text('Tất cả'),
                    selected: c.selectedCategorySlug == null && c.selectedCountrySlug == null,
                    onTap: () {
                      c.clearFilters();
                      Navigator.pop(ctx);
                    },
                  ),
                  ...c.categories.map(
                    (e) => ListTile(
                      title: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      selected: c.selectedCategorySlug == e.slug,
                      onTap: () {
                        c.selectCategory(e.slug);
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                  const Divider(height: 32),
                  Text('Quốc gia', style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  ...c.countries.map(
                    (e) => ListTile(
                      title: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      selected: c.selectedCountrySlug == e.slug,
                      onTap: () {
                        c.selectCountry(e.slug);
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _ExploreTitleRow extends StatelessWidget {
  const _ExploreTitleRow({required this.c});

  final ExploreController c;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 720;
    final sortRow = Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3F3),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SortPill(
            label: 'Mới nhất',
            selected: c.sort == ExploreSort.newest,
            onTap: () => c.setSort(ExploreSort.newest),
          ),
          _SortPill(
            label: 'Xem nhiều nhất',
            selected: c.sort == ExploreSort.popular,
            onTap: () => c.setSort(ExploreSort.popular),
          ),
        ],
      ),
    );

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Khám Phá Điện Ảnh',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Những tác phẩm được tuyển chọn kỹ lưỡng theo phong cách Editorial, mang lại trải nghiệm xem phim nghệ thuật nhất.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.onSurface.withValues(alpha: 0.6),
                height: 1.45,
              ),
        ),
      ],
    );

    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          titleBlock,
          const SizedBox(height: 16),
          Center(child: sortRow),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: titleBlock),
        sortRow,
      ],
    );
  }
}

class _SortPill extends StatelessWidget {
  const _SortPill({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        elevation: selected ? 3 : 0,
        shadowColor: AppTheme.primary.withValues(alpha: 0.12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: selected ? AppTheme.onSurface : AppTheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExploreSidebar extends StatelessWidget {
  const _ExploreSidebar({required this.c});

  final ExploreController c;

  @override
  Widget build(BuildContext context) {
    final total = c.totalForBadge;
    return SizedBox(
      width: 256,
      child: Padding(
        padding: const EdgeInsets.only(right: 24),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height - 160,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Thể Loại',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  _SidebarAllRow(
                    selected: c.selectedCategorySlug == null && c.selectedCountrySlug == null,
                    count: total,
                    onTap: c.clearFilters,
                  ),
                  const SizedBox(height: 8),
                  ...c.categories.map(
                    (e) => _SidebarLink(
                      label: e.name,
                      selected: c.selectedCategorySlug == e.slug,
                      onTap: () => c.selectCategory(e.slug),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Quốc gia',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  ...c.countries.map(
                    (e) => _SidebarLink(
                      label: e.name,
                      selected: c.selectedCountrySlug == e.slug,
                      onTap: () => c.selectCountry(e.slug),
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

class _SidebarAllRow extends StatelessWidget {
  const _SidebarAllRow({
    required this.selected,
    required this.count,
    required this.onTap,
  });

  final bool selected;
  final int? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Tất cả',
              style: TextStyle(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppTheme.primary : AppTheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
            if (count != null && count! > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFDCBF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF643800)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SidebarLink extends StatelessWidget {
  const _SidebarLink({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppTheme.primary : AppTheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      ),
    );
  }
}
