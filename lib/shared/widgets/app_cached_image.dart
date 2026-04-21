import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/network_image_url.dart';

/// Ảnh mạng: **mobile/desktop** dùng [CachedNetworkImage] (cache đĩa);
/// **Web** dùng [Image.network] — trình duyệt tải như `<img>` (tránh CORS của fetch trong `cached_network_image`).
class AppCachedImage extends StatelessWidget {
  const AppCachedImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.memCacheWidth,
    this.memCacheHeight,
    this.borderRadius,
    this.error,
    this.shimmer = true,
  });

  final String imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int? memCacheWidth;
  final int? memCacheHeight;
  final BorderRadius? borderRadius;
  final Widget? error;
  final bool shimmer;

  static const Map<String, String> _baseHttpHeaders = {
    'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
  };

  /// Header cho [CachedNetworkImage] (iOS/Android/desktop) — không dùng cho Web (xem [_buildWebImage]).
  static Map<String, String> _requestHeaders(String normalizedUrl) {
    final m = Map<String, String>.from(_baseHttpHeaders);
    final extra = webImageRequestHeaders(normalizedUrl);
    if (extra != null) m.addAll(extra);
    return m;
  }

  @override
  Widget build(BuildContext context) {
    final fallback = error ??
        ColoredBox(
          color: AppTheme.surfaceContainer,
          child: Icon(Icons.broken_image_outlined, color: Colors.grey.shade400),
        );

    if (imageUrl.isEmpty) {
      return SizedBox(width: width, height: height, child: fallback);
    }

    final url = normalizeNetworkImageUrl(imageUrl);

    if (kIsWeb) {
      return _buildWebImage(url, fallback);
    }

    Widget img = CachedNetworkImage(
      imageUrl: url,
      httpHeaders: _requestHeaders(url),
      fit: fit,
      width: width,
      height: height,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      fadeInDuration: const Duration(milliseconds: 180),
      fadeOutDuration: Duration.zero,
      placeholder: shimmer
          ? (context, u) => Shimmer.fromColors(
                baseColor: AppTheme.surfaceContainer,
                highlightColor: Colors.white,
                child: SizedBox(
                  width: width,
                  height: height,
                  child: ColoredBox(color: AppTheme.surfaceContainer),
                ),
              )
          : (context, u) => ColoredBox(color: AppTheme.surfaceContainer),
      errorWidget: (context, u, err) => fallback,
    );

    if (borderRadius != null) {
      img = ClipRRect(borderRadius: borderRadius!, child: img);
    }

    return img;
  }

  Widget _buildWebImage(String url, Widget fallback) {
    // Mặc định [WebHtmlElementStrategy.never]: engine fetch byte → cần CORS từ host ảnh.
    // CDN VSMOV/TMDB thường không gửi `Access-Control-Allow-Origin` → ảnh không hiện trên Web.
    // `prefer`: dùng `<img>` (platform view), không phụ thuộc CORS. Không truyền `headers` (HTML img không hỗ trợ).
    Widget img = Image.network(
      url,
      fit: fit,
      width: width,
      height: height,
      filterQuality: FilterQuality.low,
      cacheWidth: memCacheWidth,
      cacheHeight: memCacheHeight,
      gaplessPlayback: true,
      webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
      errorBuilder: (context, error, stackTrace) => fallback,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        if (!shimmer) {
          return SizedBox(
            width: width,
            height: height,
            child: ColoredBox(color: AppTheme.surfaceContainer),
          );
        }
        return Shimmer.fromColors(
          baseColor: AppTheme.surfaceContainer,
          highlightColor: Colors.white,
          child: SizedBox(
            width: width,
            height: height,
            child: ColoredBox(color: AppTheme.surfaceContainer),
          ),
        );
      },
    );

    if (borderRadius != null) {
      img = ClipRRect(borderRadius: borderRadius!, child: img);
    }

    return img;
  }
}
