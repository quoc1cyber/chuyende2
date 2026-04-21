import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/layout/app_layout.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/actor_credit_card.dart';
import '../../../shared/widgets/editorial_footer.dart';
import '../../../shared/widgets/editorial_pagination_bar.dart';
import '../../../shared/widgets/editorial_scaffold.dart';
import '../controllers/actors_controller.dart';

/// Diễn viên — theo Stitch `danh_s_ch_di_n_vi_n`; cast lấy từ API chi tiết phim (`?movie=slug`).
class ActorsScreen extends StatelessWidget {
  const ActorsScreen({super.key});

  static int _cols(double w) {
    if (w >= 1100) return 3;
    if (w >= 640) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ActorsController>();
    final movieSlug = GoRouterState.of(context).uri.queryParameters['movie'];

    return EditorialScaffold(
      body: c.loading
          ? SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 100),
                  const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
                  const SizedBox(height: 100),
                  const EditorialFooter(),
                ],
              ),
            )
          : movieSlug == null || movieSlug.isEmpty
              ? _EmptyPrompt()
              : c.error != null && c.detail == null
                  ? SingleChildScrollView(
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(c.error!, textAlign: TextAlign.center),
                                const SizedBox(height: 16),
                                FilledButton(
                                  onPressed: () => c.load(),
                                  child: const Text('Thử lại'),
                                ),
                              ],
                            ),
                          ),
                          const EditorialFooter(),
                        ],
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final pad = AppLayout.pagePaddingForWidth(constraints.maxWidth);
                        return CustomScrollView(
                      cacheExtent: 250,
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(pad.left, 8, pad.right, 48),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 900),
                                child: Column(
                                  children: [
                                    Text(
                                      'NGƯỜI TRUYỀN CẢM HỨNG',
                                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                            letterSpacing: 4,
                                            color: AppTheme.primary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Những Gương Mặt Điện Ảnh',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -1,
                                          ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Khám phá chân dung và hành trình nghệ thuật của những nghệ sĩ đang định hình lại ngôn ngữ điện ảnh đương đại.',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                            color: AppTheme.onSurface.withValues(alpha: 0.58),
                                            height: 1.5,
                                            fontWeight: FontWeight.w400,
                                          ),
                                    ),
                                    if (c.detail != null) ...[
                                      const SizedBox(height: 12),
                                      Text(
                                        'Phim: ${c.detail!.item.name}',
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.primary,
                                            ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (c.detail != null && c.allCredits.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                'Phim chưa có danh sách diễn viên trên API.',
                                style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.85)),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, 32),
                            sliver: SliverLayoutBuilder(
                              builder: (context, constraints) {
                                final cols = _cols(constraints.crossAxisExtent);
                                final list = c.pageCredits;
                                final cats = c.detail?.category ?? [];
                                final works = c.detail?.item.name ?? '';

                                return SliverGrid(
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: cols,
                                    mainAxisSpacing: 48,
                                    crossAxisSpacing: 24,
                                    mainAxisExtent: cols == 1 ? 520 : 500,
                                  ),
                                  delegate: SliverChildBuilderDelegate(
                                    (context, i) {
                                      return ActorCreditCard(
                                        credit: list[i],
                                        tagCategories: cats,
                                        featuredWorksLine: works,
                                      );
                                    },
                                    childCount: list.length,
                                    addAutomaticKeepAlives: false,
                                    addRepaintBoundaries: true,
                                  ),
                                );
                              },
                            ),
                          ),
                        if (c.totalPages > 1)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 48),
                              child: EditorialPaginationBar(
                                currentPage: c.page,
                                totalPages: c.totalPages,
                                onPage: c.goToPage,
                              ),
                            ),
                          ),
                        const SliverToBoxAdapter(child: EditorialFooter()),
                      ],
                    );
                      },
                    ),
    );
  }
}

class _EmptyPrompt extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Text(
                'NGƯỜI TRUYỀN CẢM HỨNG',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      letterSpacing: 4,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                'Những Gương Mặt Điện Ảnh',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 16),
              Text(
                'Mở chi tiết một bộ phim, sau đó chọn « Tất cả diễn viên » để xem dàn cast đầy đủ theo dữ liệu VSMOV.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.9), height: 1.5),
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: () => context.go(AppRoutes.explore),
                child: const Text('Khám phá phim'),
              ),
              const SizedBox(height: 32),
              const EditorialFooter(),
            ],
          ),
        ),
      ),
    );
  }
}
