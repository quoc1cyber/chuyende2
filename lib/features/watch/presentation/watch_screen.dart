import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/layout/app_layout.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/vsmov_movie_detail.dart';
import '../../../data/models/vsmov_movie_item.dart';
import '../../../shared/widgets/app_cached_image.dart';
import '../../../shared/widgets/editorial_footer.dart';
import '../../../shared/widgets/editorial_scaffold.dart';
import '../controllers/watch_controller.dart';
import 'watch_player_surface.dart';

String _plainSynopsis(String html, {int maxLen = 4000}) {
  var s = html.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (s.length > maxLen) s = '${s.substring(0, maxLen)}…';
  return s.isEmpty ? '—' : s;
}

String? _approxDurationLabel(String? time) {
  if (time == null || time.isEmpty) return null;
  if (RegExp(r'\d{1,2}:\d{2}:\d{2}').hasMatch(time)) return time;
  final m = RegExp(r'(\d+)').firstMatch(time);
  if (m == null) return time;
  final min = int.tryParse(m.group(1) ?? '');
  if (min == null || min <= 0) return time;
  final h = min ~/ 60;
  final mm = min % 60;
  return '$h:${mm.toString().padLeft(2, '0')}:00';
}

class WatchScreen extends StatelessWidget {
  const WatchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<WatchController>();

    if (c.loading) {
      return EditorialScaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 80),
              const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
              const SizedBox(height: 80),
              const EditorialFooter(),
            ],
          ),
        ),
      );
    }
    if (c.error != null) {
      return EditorialScaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(c.error!),
              ),
              const EditorialFooter(),
            ],
          ),
        ),
      );
    }
    final d = c.detail;
    if (d == null) {
      return EditorialScaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Không có dữ liệu')),
              ),
              const EditorialFooter(),
            ],
          ),
        ),
      );
    }

    final links = d.embedLinks;
    if (links.isEmpty) {
      return EditorialScaffold(
        title: d.item.name,
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Chưa có link phát (đang cập nhật).')),
              ),
              const EditorialFooter(),
            ],
          ),
        ),
      );
    }

    final idx = c.selectedEpisodeIndex.clamp(0, links.length - 1);
    final playUrl = links[idx].linkEmbed;
    final genres = d.category.map((e) => e.name.toUpperCase()).join(' • ');
    final badge = d.quality.trim().isNotEmpty ? d.quality.toUpperCase() : 'PREMIUM';
    final directorLine = d.director.isEmpty ? '—' : d.director.join(', ');
    final actorsLine = d.actors.isEmpty
        ? '—'
        : d.actors.take(6).map((a) => a.name).join(', ');
    final vote = d.item.voteAverage;
    final ratingLine = vote != null && vote.isNotEmpty ? '$vote / 10' : '—';

    return EditorialScaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final edge = AppLayout.pagePaddingForWidth(constraints.maxWidth);
          final wide = constraints.maxWidth >= 1000;
          final main = _WatchMainColumn(
            detail: d,
            playUrl: playUrl,
            episodeIndex: idx,
            episodeCount: links.length,
            genres: genres,
            badge: badge,
            directorLine: directorLine,
            actorsLine: actorsLine,
            ratingLine: ratingLine,
            synopsis: _plainSynopsis(d.content),
            onEpisodeChanged: (i) => context.read<WatchController>().selectEpisode(i),
          );
          final side = _WatchSidebar(related: c.related);

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(edge.left, 16, edge.right, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 3, child: main),
                              const SizedBox(width: 32),
                              Expanded(flex: 1, child: side),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              main,
                              const SizedBox(height: 28),
                              side,
                            ],
                          ),
                    const EditorialFooter(),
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

class _WatchMainColumn extends StatelessWidget {
  const _WatchMainColumn({
    required this.detail,
    required this.playUrl,
    required this.episodeIndex,
    required this.episodeCount,
    required this.genres,
    required this.badge,
    required this.directorLine,
    required this.actorsLine,
    required this.ratingLine,
    required this.synopsis,
    required this.onEpisodeChanged,
  });

  final VsmovMovieDetail detail;
  final String playUrl;
  final int episodeIndex;
  final int episodeCount;
  final String genres;
  final String badge;
  final String directorLine;
  final String actorsLine;
  final String ratingLine;
  final String synopsis;
  final ValueChanged<int> onEpisodeChanged;

  Future<void> _share(BuildContext context) async {
    final text = '${detail.item.name}\n$playUrl';
    await SharePlus.instance.share(ShareParams(text: text, subject: detail.item.name));
  }

  Future<void> _download(BuildContext context) async {
    if (looksLikeDirectVideoUrl(playUrl)) {
      final u = Uri.parse(playUrl);
      if (await canLaunchUrl(u)) {
        await launchUrl(u, mode: LaunchMode.externalApplication);
      }
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Link nhúng web không cho tải trực tiếp. Hãy tải từ trang nguồn trong trình duyệt.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = detail.item;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                genres.isEmpty ? '—' : genres,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.onSurface.withValues(alpha: 0.7),
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          item.name,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppTheme.onSurface,
                height: 1.05,
              ),
        ),
        if (episodeCount > 1) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tập / nguồn phát',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: episodeIndex,
                    items: [
                      for (var i = 0; i < episodeCount; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(
                            detail.embedLinks[i].name.isNotEmpty
                                ? detail.embedLinks[i].name
                                : 'Nguồn ${i + 1}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) onEpisodeChanged(v);
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        WatchPlayerSurface(
          key: ValueKey<String>(playUrl),
          url: playUrl,
          onBack: () => context.pop(),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Danh sách xem sau — cần đăng nhập / backend.')),
                );
              },
              icon: const Icon(Icons.add_circle_outline, color: AppTheme.primary),
              label: const Text('Danh sách của tôi', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            TextButton.icon(
              onPressed: () => _share(context),
              icon: Icon(Icons.share_outlined, color: AppTheme.onSurface.withValues(alpha: 0.7)),
              label: Text(
                'Chia sẻ',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.onSurface.withValues(alpha: 0.75),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => _download(context),
              icon: Icon(Icons.download_outlined, color: AppTheme.onSurface.withValues(alpha: 0.7)),
              label: Text(
                'Tải về',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.onSurface.withValues(alpha: 0.75),
                ),
              ),
            ),
            PopupMenuButton<String>(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.subtitles_outlined, size: 22),
                    const SizedBox(width: 6),
                    Text(
                      detail.lang.trim().isNotEmpty ? detail.lang.toUpperCase() : 'PHỤ ĐỀ',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ],
                ),
              ),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'info',
                  enabled: false,
                  child: Text(
                    detail.lang.trim().isNotEmpty
                        ? 'Ngôn ngữ / phụ đề: ${detail.lang}'
                        : 'Phụ đề tùy theo nguồn phát (WebView).',
                    style: TextStyle(color: AppTheme.onSurface.withValues(alpha: 0.85), fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, c2) {
            final twoCol = c2.maxWidth >= 640;
            final synopsisBlock = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tóm tắt phim',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Text(
                  synopsis,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    fontWeight: FontWeight.w300,
                    color: AppTheme.onSurface.withValues(alpha: 0.72),
                  ),
                ),
              ],
            );
            final metaCard = _MetaCard(
              directorLine: directorLine,
              actorsLine: actorsLine,
              year: '${item.year}',
              ratingLine: ratingLine,
            );
            if (twoCol) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: synopsisBlock),
                  const SizedBox(width: 24),
                  Expanded(flex: 1, child: metaCard),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                synopsisBlock,
                const SizedBox(height: 20),
                metaCard,
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MetaCard extends StatelessWidget {
  const _MetaCard({
    required this.directorLine,
    required this.actorsLine,
    required this.year,
    required this.ratingLine,
  });

  final String directorLine;
  final String actorsLine;
  final String year;
  final String ratingLine;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _metaRow('Đạo diễn', directorLine, bold: true),
          const SizedBox(height: 18),
          _metaRow('Diễn viên chính', actorsLine, bold: false),
          const SizedBox(height: 18),
          _metaRow('Năm phát hành', year, bold: false),
          const SizedBox(height: 18),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ĐÁNH GIÁ',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.onSurface.withValues(alpha: 0.4),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.star, size: 18, color: AppTheme.primary),
                  const SizedBox(width: 6),
                  Text(ratingLine, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaRow(String label, String value, {required bool bold}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.onSurface.withValues(alpha: 0.4),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            fontSize: 15,
            color: AppTheme.onSurface,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _WatchSidebar extends StatelessWidget {
  const _WatchSidebar({required this.related});

  final List<VsmovMovieItem> related;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Phim liên quan',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            TextButton(
              onPressed: () => context.go(AppRoutes.explore),
              child: const Text('Xem tất cả', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (related.isEmpty)
          Text(
            'Chưa có phim liên quan.',
            style: TextStyle(color: AppTheme.onSurface.withValues(alpha: 0.5)),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: related.length,
            separatorBuilder: (context, index) => const SizedBox(height: 20),
            itemBuilder: (context, i) {
              final m = related[i];
              final dur = _approxDurationLabel(m.time);
              return _RelatedTile(
                movie: m,
                durationLabel: dur,
                onTap: () => context.push(AppRoutes.watch(m.slug)),
              );
            },
          ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primary.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Gói Premium',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Trải nghiệm chất lượng cao (HD/4K tùy nguồn) và âm thanh tốt nhất thiết bị hỗ trợ.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: AppTheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RelatedTile extends StatelessWidget {
  const _RelatedTile({
    required this.movie,
    required this.durationLabel,
    required this.onTap,
  });

  final VsmovMovieItem movie;
  final String? durationLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final poster = movie.displayPoster;
    final sub = [
      if (movie.categoryNames.isNotEmpty) movie.categoryNames.first,
      '${movie.year}',
    ].join(' • ');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  poster.isNotEmpty
                      ? Positioned.fill(
                          child: AppCachedImage(
                            imageUrl: poster,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            memCacheWidth: 400,
                            error: Container(color: AppTheme.surfaceContainer),
                          ),
                        )
                      : Container(color: AppTheme.surfaceContainer),
                  if (durationLabel != null && durationLabel!.isNotEmpty)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          durationLabel!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            movie.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}
