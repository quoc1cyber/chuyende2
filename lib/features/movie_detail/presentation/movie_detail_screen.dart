import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/layout/app_layout.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/vsmov_actor_credit.dart';
import '../../../data/models/vsmov_movie_detail.dart';
import '../../../data/models/vsmov_movie_item.dart';
import '../../../shared/widgets/app_cached_image.dart';
import '../../../shared/widgets/editorial_footer.dart';
import '../../../shared/widgets/editorial_loading_skeleton.dart';
import '../../../shared/widgets/editorial_scaffold.dart';
import '../controllers/movie_detail_controller.dart';

String _plainSynopsis(String html, {int maxLen = 4000}) {
  var s = html.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (s.length > maxLen) s = '${s.substring(0, maxLen).trim()}…';
  return s;
}

double _heroTitleFontSize(double width) {
  if (width > 900) return 52;
  if (width < 360) return 26;
  return 36;
}

String _formatDurationLine(String? t) {
  if (t == null || t.trim().isEmpty) return '—';
  final x = t.trim();
  if (x.contains('giờ') || x.contains('phút')) return x;
  final n = int.tryParse(x.replaceAll(RegExp(r'[^0-9]'), ''));
  if (n == null || n <= 0) return x;
  if (n < 24 && !x.contains(':')) {
    final h = n ~/ 60;
    final m = n % 60;
    if (h > 0) return m > 0 ? '$h giờ $m phút' : '$h giờ';
    return '$n phút';
  }
  return x;
}

String _genreLine(VsmovMovieDetail d) {
  if (d.category.isEmpty) return '—';
  return d.category.map((c) => c.name).join(', ');
}

/// Chi tiết phim — layout Stitch `chi_ti_t_phim` (hero + 2 cột + đề cử).
class MovieDetailScreen extends StatelessWidget {
  const MovieDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<MovieDetailController>();
    final contentPad = AppLayout.pagePaddingForWidth(MediaQuery.sizeOf(context).width);

    return EditorialScaffold(
      body: c.loading
          ? const CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: MovieDetailHeroSkeleton()),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: AppTheme.primary),
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: EditorialFooter()),
              ],
            )
          : c.error != null
              ? SingleChildScrollView(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(c.error!),
                      ),
                      const EditorialFooter(),
                    ],
                  ),
                )
              : c.detail == null
                  ? SingleChildScrollView(
                      child: Column(
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: Text('Không có dữ liệu')),
                          ),
                          const EditorialFooter(),
                        ],
                      ),
                    )
                  : CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: _StitchHero(
                            slug: slug,
                            detail: c.detail!,
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(contentPad.left, 40, contentPad.right, 40),
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final wide = constraints.maxWidth >= 1000;
                                    final main = _MainColumn(slug: slug, detail: c.detail!);
                                    final side = _SidebarColumn(detail: c.detail!, related: c.related);
                                    if (wide) {
                                      return Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(flex: 8, child: main),
                                          const SizedBox(width: 48),
                                          Expanded(flex: 4, child: side),
                                        ],
                                      );
                                    }
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        main,
                                        const SizedBox(height: 40),
                                        side,
                                      ],
                                    );
                                  },
                                ),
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

class _StitchHero extends StatelessWidget {
  const _StitchHero({required this.slug, required this.detail});

  final String slug;
  final VsmovMovieDetail detail;

  @override
  Widget build(BuildContext context) {
    final item = detail.item;
    final backdrop = item.displayBackdrop;
    final vote = item.voteAverage;
    final genres = _genreLine(detail);
    final dur = _formatDurationLine(detail.time.isNotEmpty ? detail.time : item.time);
    final h = MediaQuery.sizeOf(context).height;
    final sw = MediaQuery.sizeOf(context).width;
    final heroH = (h * (sw < 600 ? 0.52 : 0.58)).clamp(360.0, 620.0);
    final wide = sw >= 720;
    final heroPad = AppLayout.pagePaddingForWidth(sw);

    return SizedBox(
      height: heroH,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (backdrop.isNotEmpty)
            Positioned.fill(
              child: AppCachedImage(
                imageUrl: backdrop,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                memCacheWidth: 1200,
                error: ColoredBox(color: AppTheme.surfaceContainer),
              ),
            )
          else
            ColoredBox(color: AppTheme.surfaceContainer),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0x00FBF9F8),
                    const Color(0xCCFBF9F8),
                    AppTheme.surface,
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            left: heroPad.left,
            right: heroPad.right,
            bottom: 28,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _HeroPoster(url: item.displayPoster),
                          const SizedBox(width: 40),
                          Expanded(child: _HeroMetaBlock(slug: slug, detail: detail, vote: vote, genres: genres, dur: dur)),
                        ],
                      )
                    : _HeroMetaBlock(slug: slug, detail: detail, vote: vote, genres: genres, dur: dur),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPoster extends StatelessWidget {
  const _HeroPoster({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: 2 / 3,
          child: url.isEmpty
              ? ColoredBox(color: AppTheme.surfaceContainer)
              : AppCachedImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                  borderRadius: BorderRadius.circular(14),
                  memCacheWidth: 520,
                  error: ColoredBox(color: AppTheme.surfaceContainer),
                ),
        ),
      ),
    );
  }
}

class _HeroMetaBlock extends StatelessWidget {
  const _HeroMetaBlock({
    required this.slug,
    required this.detail,
    required this.vote,
    required this.genres,
    required this.dur,
  });

  final String slug;
  final VsmovMovieDetail detail;
  final String? vote;
  final String genres;
  final String dur;

  Future<void> _share(BuildContext context) async {
    final t = '${detail.item.name} — ${detail.item.slug}';
    await Clipboard.setData(ClipboardData(text: t));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã sao chép thông tin phim.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = detail.item;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.primaryContainer,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'THỊNH HÀNH',
                style: AppTheme.labelSm().copyWith(
                  color: const Color(0xFF643800),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Phát hành: ${item.year > 0 ? item.year : '—'}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.onSurfaceVariant.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          item.name,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -1.5,
                height: 1.0,
                fontSize: _heroTitleFontSize(MediaQuery.sizeOf(context).width),
              ),
        ),
        if (item.originName.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            item.originName,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppTheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star_rounded, color: AppTheme.primary, size: 22),
                const SizedBox(width: 4),
                Text(
                  vote ?? '—',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ],
            ),
            _Dot(),
            Text(dur, style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.9), fontWeight: FontWeight.w500)),
            _Dot(),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Text(
                genres,
                style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.9), fontWeight: FontWeight.w500),
              ),
            ),
            _Dot(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.outlineVariant),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                detail.quality.isNotEmpty ? detail.quality : 'HD',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              onPressed: () => context.push(AppRoutes.watch(slug)),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Xem ngay'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Danh sách xem sau — cần đăng nhập / backend.')),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Lưu vào danh sách'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                foregroundColor: AppTheme.onSurface,
                side: const BorderSide(color: Color(0xFFE4E2E1)),
                backgroundColor: Colors.white,
              ),
            ),
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.onSurface,
                side: const BorderSide(color: Color(0xFFE4E2E1)),
              ),
              onPressed: () => _share(context),
              icon: const Icon(Icons.share_rounded),
            ),
          ],
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        color: AppTheme.outlineVariant,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _MainColumn extends StatelessWidget {
  const _MainColumn({required this.slug, required this.detail});

  final String slug;
  final VsmovMovieDetail detail;

  @override
  Widget build(BuildContext context) {
    final syn = detail.content.isEmpty ? '—' : _plainSynopsis(detail.content);
    final actors = detail.actors;
    final showCast = actors.take(10).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tóm tắt phim',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        SelectableText(
          syn,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                height: 1.65,
                color: AppTheme.onSurfaceVariant.withValues(alpha: 0.92),
                fontWeight: FontWeight.w400,
              ),
        ),
        const SizedBox(height: 48),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Dàn diễn viên',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (actors.isNotEmpty)
              TextButton(
                onPressed: () => context.push(AppRoutes.actorsForMovie(slug)),
                child: const Text('Xem tất cả'),
              ),
          ],
        ),
        const SizedBox(height: 20),
        if (showCast.isEmpty)
          Text('—', style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7)))
        else
          LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              final cross = w > 900 ? 5 : (w > 600 ? 4 : 2);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cross,
                  mainAxisSpacing: 24,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.72,
                ),
                itemCount: showCast.length,
                itemBuilder: (context, i) => _CastCell(credit: showCast[i]),
              );
            },
          ),
      ],
    );
  }
}

class _CastCell extends StatelessWidget {
  const _CastCell({required this.credit});

  final VsmovActorCredit credit;

  static String _initials(String name) {
    final p = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (p.isEmpty) return '?';
    if (p.length == 1) return p[0].substring(0, 1).toUpperCase();
    return '${p[0][0]}${p[p.length - 1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final url = credit.avatarUrl ?? '';
    final role = credit.character;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.08),
                blurRadius: 16,
              ),
            ],
          ),
          child: ClipOval(
            child: url.isNotEmpty
                ? AppCachedImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    width: 96,
                    height: 96,
                    memCacheWidth: 192,
                    error: _fallback(),
                  )
                : _fallback(),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          credit.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        const SizedBox(height: 4),
        Text(
          role != null && role.isNotEmpty ? 'Vai: $role' : 'Vai: —',
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant.withValues(alpha: 0.85)),
        ),
      ],
    );
  }

  Widget _fallback() {
    return ColoredBox(
      color: AppTheme.surfaceContainer,
      child: Center(
        child: Text(
          _initials(credit.name),
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: AppTheme.primary.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

class _SidebarColumn extends StatelessWidget {
  const _SidebarColumn({required this.detail, required this.related});

  final VsmovMovieDetail detail;
  final List<VsmovMovieItem> related;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DetailInfoCard(detail: detail),
        const SizedBox(height: 32),
        Text(
          'Đề cử cho bạn',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        if (related.isEmpty)
          Text(
            'Đang cập nhật gợi ý.',
            style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7)),
          )
        else
          ...related.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _RecTile(item: m),
              )),
      ],
    );
  }
}

class _DetailInfoCard extends StatelessWidget {
  const _DetailInfoCard({required this.detail});

  final VsmovMovieDetail detail;

  @override
  Widget build(BuildContext context) {
    final item = detail.item;
    final dir = detail.director.isEmpty ? '—' : detail.director.join(', ');
    final country = item.countryName ?? detail.tmdbCountriesLine ?? '—';
    final lang = detail.lang.isNotEmpty ? detail.lang : '—';
    final age = detail.ageRating;

    Widget row(String label, Widget value) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Text(
                label,
                style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.85)),
              ),
            ),
            Expanded(
              flex: 3,
              child: value,
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Thông tin chi tiết',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 20),
          row(
            'Đạo diễn',
            Text(dir, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          const Divider(height: 1),
          row(
            'Quốc gia',
            Text(country, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          const Divider(height: 1),
          row(
            'Ngôn ngữ',
            Text(lang, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          const Divider(height: 1),
          row(
            'Đánh giá độ tuổi',
            age != null && age.isNotEmpty
                ? Text(
                    age,
                    style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFBA1A1A)),
                  )
                : const Text('—', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _RecTile extends StatelessWidget {
  const _RecTile({required this.item});

  final VsmovMovieItem item;

  @override
  Widget build(BuildContext context) {
    final url = item.displayPoster;
    final g = item.categoryNames.isNotEmpty ? item.categoryNames.first : 'Phim';
    final y = item.year > 0 ? '${item.year}' : '—';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push(AppRoutes.movieDetail(item.slug)),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 72,
                  height: 108,
                  child: url.isEmpty
                      ? ColoredBox(color: AppTheme.surfaceContainer)
                      : AppCachedImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          width: 72,
                          height: 108,
                          memCacheWidth: 200,
                          error: ColoredBox(color: AppTheme.surfaceContainer),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$y • $g',
                      style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant.withValues(alpha: 0.85)),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.star_rounded, size: 16, color: AppTheme.primary),
                        const SizedBox(width: 2),
                        Text(
                          item.voteAverage ?? '—',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
