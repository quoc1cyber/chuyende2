import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/layout/app_layout.dart';
import '../../core/theme/app_theme.dart';

/// Skeleton trang chủ (hero + strip + vài ô lưới).
class HomeScreenSkeleton extends StatelessWidget {
  const HomeScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final pad = AppLayout.pagePaddingForWidth(constraints.maxWidth);
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Shimmer.fromColors(
                baseColor: AppTheme.surfaceContainer,
                highlightColor: Colors.white,
                child: Container(
                  height: (MediaQuery.sizeOf(context).height * 0.45).clamp(280.0, 520.0),
                  width: double.infinity,
                  color: AppTheme.surfaceContainer,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad.left, 28, pad.right, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _line(180, 28),
                    const SizedBox(height: 10),
                    _line(48, 6),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 360,
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, 0),
                  scrollDirection: Axis.horizontal,
                  itemCount: 5,
                  separatorBuilder: (context, index) => const SizedBox(width: 16),
                  itemBuilder: (context, index) => Shimmer.fromColors(
                    baseColor: AppTheme.surfaceContainer,
                    highlightColor: Colors.white,
                    child: Container(
                      width: 200,
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: ColoredBox(
                color: AppTheme.surfaceContainer,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(pad.left, 36, pad.right, 48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _line(220, 28),
                      const SizedBox(height: 24),
                      ...List.generate(3, (_) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Shimmer.fromColors(
                              baseColor: Colors.grey.shade300,
                              highlightColor: Colors.white,
                              child: Container(
                                height: 120,
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceContainer,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          )),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _line(double w, double h) {
    return Shimmer.fromColors(
      baseColor: AppTheme.surfaceContainer,
      highlightColor: Colors.white,
      child: Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainer,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}

/// Skeleton màn Khám phá: tiêu đề + mô tả giả + lưới (cùng vibe trang chủ).
class ExploreScreenSkeleton extends StatelessWidget {
  const ExploreScreenSkeleton({super.key, this.crossAxisCount = 2});

  final int crossAxisCount;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final pad = AppLayout.pagePaddingForWidth(constraints.maxWidth);
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Shimmer.fromColors(
                      baseColor: AppTheme.surfaceContainer,
                      highlightColor: Colors.white,
                      child: Container(
                        width: 280,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Shimmer.fromColors(
                      baseColor: AppTheme.surfaceContainer,
                      highlightColor: Colors.white,
                      child: Container(
                        width: double.infinity,
                        height: 14,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Shimmer.fromColors(
                      baseColor: AppTheme.surfaceContainer,
                      highlightColor: Colors.white,
                      child: Container(
                        width: constraints.maxWidth * 0.72,
                        height: 14,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Shimmer.fromColors(
                        baseColor: AppTheme.surfaceContainer,
                        highlightColor: Colors.white,
                        child: Container(
                          width: 220,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, 0),
                child: MovieGridSkeleton(crossAxisCount: crossAxisCount),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Skeleton lưới khám phá / tìm kiếm.
class MovieGridSkeleton extends StatelessWidget {
  const MovieGridSkeleton({super.key, this.crossAxisCount = 2});

  final int crossAxisCount;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 8),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 28,
        crossAxisSpacing: 28,
        childAspectRatio: 0.5,
      ),
      itemCount: 8,
      itemBuilder: (context, index) => Shimmer.fromColors(
        baseColor: AppTheme.surfaceContainer,
        highlightColor: Colors.white,
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

/// Khối hero chi tiết phim (backdrop + poster placeholder).
class MovieDetailHeroSkeleton extends StatelessWidget {
  const MovieDetailHeroSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final sw = MediaQuery.sizeOf(context).width;
    final heroH = (h * (sw < 600 ? 0.52 : 0.58)).clamp(360.0, 620.0);
    return Shimmer.fromColors(
      baseColor: AppTheme.surfaceContainer,
      highlightColor: Colors.white,
      child: Container(
        height: heroH,
        width: double.infinity,
        color: AppTheme.surfaceContainer,
      ),
    );
  }
}
