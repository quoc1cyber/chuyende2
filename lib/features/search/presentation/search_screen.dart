import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/layout/app_layout.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/vsmov_filter_option.dart';
import '../../../shared/widgets/editorial_footer.dart';
import '../../../shared/widgets/editorial_scaffold.dart';
import '../../../shared/widgets/search_movie_card.dart';
import '../controllers/movie_search_controller.dart';

/// Tìm kiếm — layout theo Stitch `t_m_ki_m_phim/code.html`.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _text = TextEditingController();

  static int _gridColumns(double w) {
    if (w >= 1400) return 5;
    if (w >= 1100) return 4;
    if (w >= 800) return 3;
    if (w >= 420) return 2;
    return 1;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<MovieSearchController>();
    final sw = MediaQuery.sizeOf(context).width;
    final pad = AppLayout.pagePaddingForWidth(sw);
    final titleStyle = sw < 600
        ? Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5)
        : Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -1);

    return EditorialScaffold(
      body: CustomScrollView(
        cacheExtent: 250,
        slivers: [
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(pad.left, 8, pad.right, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Tìm Kiếm Cảm Hứng',
                        textAlign: TextAlign.center,
                        style: titleStyle,
                      ),
                      const SizedBox(height: 28),
                      TextField(
                        controller: _text,
                        style: Theme.of(context).textTheme.titleMedium,
                        decoration: InputDecoration(
                          hintText: 'Tên phim, đạo diễn hoặc thể loại...',
                          hintStyle: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.45)),
                          prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primary, size: 28),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(999)),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(color: AppTheme.primaryContainer, width: 2),
                          ),
                          filled: true,
                          fillColor: AppTheme.surfaceContainer,
                          contentPadding: const EdgeInsets.symmetric(vertical: 22, horizontal: 8),
                        ),
                        onSubmitted: (v) => context.read<MovieSearchController>().search(v),
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.center,
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          Text(
                            'GỢI Ý:',
                            style: AppTheme.labelSm().copyWith(
                              letterSpacing: 2,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.onSurfaceVariant.withValues(alpha: 0.55),
                            ),
                          ),
                          ...['Hành động', 'Kinh dị', 'Hoạt hình', 'Tâm lý', 'Viễn tưởng'].map(
                            (s) => _SuggestionChip(
                              label: s,
                              onPressed: () {
                                _text.text = s;
                                context.read<MovieSearchController>().search(s);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 36),
                      _FilterBar(c: c),
                      if (c.loading && !c.loadingMore)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: LinearProgressIndicator(color: AppTheme.primary, minHeight: 3),
                        ),
                      if (c.error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            c.error!,
                            style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverLayoutBuilder(
            builder: (context, constraints) {
              final cols = _gridColumns(constraints.crossAxisExtent);
              final items = c.displayedItems;

              if (c.loading && c.rawItems.isEmpty) {
                return const SliverToBoxAdapter(child: SizedBox(height: 120));
              }

              if (!c.loading && items.isEmpty) {
                final msg = c.rawItems.isNotEmpty
                    ? 'Không có phim phù hợp bộ lọc. Thử bỏ lọc năm hoặc thể loại.'
                    : 'Không có dữ liệu. Kiểm tra kết nối hoặc thử từ khóa khác.';
                return SliverPadding(
                  padding: EdgeInsets.fromLTRB(pad.left, 48, pad.right, 48),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: Text(
                        msg,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.85)),
                      ),
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: EdgeInsets.fromLTRB(pad.left, 20, pad.right, 32),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    mainAxisSpacing: 24,
                    crossAxisSpacing: 24,
                    childAspectRatio: 2 / 3,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      final m = items[i];
                      return SearchMovieCard(
                        item: m,
                        onTap: () => context.push(AppRoutes.movieDetail(m.slug)),
                      );
                    },
                    childCount: items.length,
                    addAutomaticKeepAlives: false,
                    addRepaintBoundaries: true,
                  ),
                ),
              );
            },
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, 48),
                  child: c.hasMore
                      ? FilledButton(
                          onPressed: c.loadingMore ? null : () => c.loadMore(),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 18),
                            textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                          child: c.loadingMore
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Tải thêm kết quả'),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: EditorialFooter()),
        ],
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEAE8E7),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.c});

  final MovieSearchController c;

  static String _nameForSlug(List<VsmovFilterOption> opts, String? slug) {
    if (slug == null) return '';
    for (final e in opts) {
      if (e.slug == slug) return e.name;
    }
    return slug;
  }

  @override
  Widget build(BuildContext context) {
    final catItems = <String?>[null, ...c.categories.map((e) => e.slug)];
    final countryItems = <String?>[null, ...c.countries.map((e) => e.slug)];
    final yearItems = <int?>[null, 2024, 2023, 2022, -1];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3F3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 640;
          final filters = Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _NullableDropdown<String?>(
                value: catItems.contains(c.categorySlug) ? c.categorySlug : null,
                items: catItems,
                hint: 'Thể loại',
                labelFor: (v) => v == null ? 'Thể loại' : _nameForSlug(c.categories, v),
                onChanged: c.setCategoryFilter,
              ),
              _NullableDropdown<int?>(
                value: yearItems.contains(c.yearFilter) ? c.yearFilter : null,
                items: yearItems,
                hint: 'Năm phát hành',
                labelFor: (v) {
                  if (v == null) return 'Năm phát hành';
                  if (v == -1) return 'Trước 2020';
                  return '$v';
                },
                onChanged: c.setYearFilter,
              ),
              _NullableDropdown<String?>(
                value: countryItems.contains(c.countrySlug) ? c.countrySlug : null,
                items: countryItems,
                hint: 'Quốc gia',
                labelFor: (v) => v == null ? 'Quốc gia' : _nameForSlug(c.countries, v),
                onChanged: c.setCountryFilter,
              ),
            ],
          );

          final summary = Text(
            c.resultsSummary,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.onSurfaceVariant.withValues(alpha: 0.75),
            ),
          );

          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                filters,
                const SizedBox(height: 12),
                summary,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: filters),
              const SizedBox(width: 16),
              Flexible(child: Align(alignment: Alignment.centerRight, child: summary)),
            ],
          );
        },
      ),
    );
  }
}

class _NullableDropdown<T> extends StatelessWidget {
  const _NullableDropdown({
    required this.value,
    required this.items,
    required this.hint,
    required this.labelFor,
    required this.onChanged,
  });

  final T? value;
  final List<T?> items;
  final String hint;
  final String Function(T? v) labelFor;
  final void Function(T? v) onChanged;

  @override
  Widget build(BuildContext context) {
    final v = items.contains(value) ? value : items.first;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T?>(
          value: v,
          isDense: true,
          hint: Text(hint),
          icon: Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: Colors.grey.shade700),
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.onSurface),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          items: items
              .map(
                (e) => DropdownMenuItem<T?>(
                  value: e,
                  child: Text(labelFor(e)),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
