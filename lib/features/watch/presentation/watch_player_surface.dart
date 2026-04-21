import 'package:chewie/chewie.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/theme/app_theme.dart';
import 'watch_iframe_stub.dart' if (dart.library.html) 'watch_iframe_web.dart';

/// URL trông giống file stream trực tiếp (video_player); còn lại dùng WebView hoặc mở ngoài.
bool looksLikeDirectVideoUrl(String url) {
  final t = url.trim().toLowerCase();
  if (t.isEmpty || t.startsWith('blob:') || t.startsWith('data:')) return false;
  try {
    final u = Uri.parse(url);
    final p = u.path.toLowerCase();
    final seg = p.split('/').last;
    if (seg.endsWith('.mp4') ||
        seg.endsWith('.webm') ||
        seg.endsWith('.m3u8') ||
        seg.endsWith('.mkv')) {
      return true;
    }
    if (t.contains('.m3u8')) return true;
  } catch (_) {}
  return false;
}

bool _inlineWebViewSupported() {
  if (kIsWeb) return true;
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
    case TargetPlatform.iOS:
    case TargetPlatform.macOS:
      return true;
    default:
      return false;
  }
}

/// Phát MP4/HLS bằng Chewie; nhúng embed: **Web** dùng iframe HTML (`allow` + fullscreen), mobile dùng WebView.
class WatchPlayerSurface extends StatefulWidget {
  const WatchPlayerSurface({
    super.key,
    required this.url,
    this.onBack,
  });

  final String url;
  final VoidCallback? onBack;

  @override
  State<WatchPlayerSurface> createState() => _WatchPlayerSurfaceState();
}

class _WatchPlayerSurfaceState extends State<WatchPlayerSurface> {
  ChewieController? _chewie;
  WebViewController? _web;
  bool _webLoading = true;
  bool _useVideo = false;
  bool _fallbackEmbed = false;
  /// Chỉ trên Web: iframe gốc (tránh `setJavaScriptMode` không tồn tại trên `webview_flutter_web`).
  bool _useWebHtmlEmbed = false;

  @override
  void initState() {
    super.initState();
    _useVideo = looksLikeDirectVideoUrl(widget.url);
    if (_useVideo) {
      _initVideo();
    } else if (_inlineWebViewSupported()) {
      if (kIsWeb) {
        setState(() {
          _useWebHtmlEmbed = true;
          _webLoading = false;
        });
      } else {
        _initWebViewMobile();
      }
    } else {
      _fallbackEmbed = true;
    }
  }

  Future<void> _initVideo() async {
    try {
      final c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      final chewie = ChewieController(
        videoPlayerController: c,
        autoPlay: false,
        looping: false,
        aspectRatio: 16 / 9,
        allowFullScreen: true,
        allowMuting: true,
        showControls: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: AppTheme.primary,
          handleColor: AppTheme.primary,
          backgroundColor: Colors.white24,
          bufferedColor: Colors.white38,
        ),
      );
      setState(() => _chewie = chewie);
    } catch (_) {
      if (!mounted) return;
      if (_inlineWebViewSupported()) {
        if (kIsWeb) {
          setState(() {
            _useVideo = false;
            _fallbackEmbed = false;
            _useWebHtmlEmbed = true;
            _webLoading = false;
          });
        } else {
          setState(() {
            _useVideo = false;
            _fallbackEmbed = false;
          });
          await _initWebViewMobile();
        }
      } else {
        setState(() {
          _useVideo = false;
          _fallbackEmbed = true;
        });
      }
    }
  }

  /// Android / iOS / macOS — đầy đủ WebView API.
  Future<void> _initWebViewMobile() async {
    final ctrl = WebViewController();
    await ctrl.setJavaScriptMode(JavaScriptMode.unrestricted);
    await ctrl.setBackgroundColor(Colors.black);
    await ctrl.setNavigationDelegate(
      NavigationDelegate(
        onPageFinished: (_) {
          if (mounted) setState(() => _webLoading = false);
        },
      ),
    );

    setState(() {
      _web = ctrl;
      _webLoading = true;
    });

    try {
      await ctrl.loadRequest(Uri.parse(widget.url));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _web = null;
        _fallbackEmbed = true;
        _webLoading = false;
      });
    }
  }

  Future<void> _openExternal() async {
    final u = Uri.parse(widget.url);
    if (await canLaunchUrl(u)) {
      await launchUrl(u, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _chewie?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          color: Colors.black,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_useVideo && _chewie != null)
                Chewie(controller: _chewie!)
              else if (_useVideo && _chewie == null)
                const Center(child: CircularProgressIndicator(color: AppTheme.primary))
              else if (kIsWeb && _useWebHtmlEmbed && !_fallbackEmbed)
                WatchWebEmbed(url: widget.url)
              else if (!_useVideo && _web != null && !_fallbackEmbed)
                Stack(
                  fit: StackFit.expand,
                  children: [
                    WebViewWidget(controller: _web!),
                    if (_webLoading)
                      const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
                  ],
                )
              else
                _EmbedFallback(onOpenBrowser: _openExternal, url: widget.url),
              Positioned(
                top: 10,
                left: 10,
                child: Material(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    tooltip: 'Quay lại',
                    onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmbedFallback extends StatelessWidget {
  const _EmbedFallback({required this.onOpenBrowser, required this.url});

  final VoidCallback onOpenBrowser;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.play_circle_outline, size: 56, color: Colors.white70),
          const SizedBox(height: 12),
          Text(
            'Không nhúng được trang phát (giới hạn nền tảng hoặc chặn iframe).',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onOpenBrowser,
            icon: const Icon(Icons.open_in_new),
            label: const Text('Mở phát trong trình duyệt'),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primary),
          ),
        ],
      ),
    );
  }
}
