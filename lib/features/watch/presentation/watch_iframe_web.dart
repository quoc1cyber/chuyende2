import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// Iframe nhúng player trên trình duyệt — có `allow` / fullscreen cho video embed.
class WatchWebEmbed extends StatefulWidget {
  const WatchWebEmbed({super.key, required this.url});

  final String url;

  @override
  State<WatchWebEmbed> createState() => _WatchWebEmbedState();
}

class _WatchWebEmbedState extends State<WatchWebEmbed> {
  static int _nextId = 0;
  late final String _viewType = 'watch_embed_${_nextId++}_${widget.url.hashCode}';

  @override
  void initState() {
    super.initState();
    final iframe = web.HTMLIFrameElement()
      ..src = widget.url
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%'
      ..allowFullscreen = true
      ..allow =
          'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share; fullscreen';

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) => iframe);
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
