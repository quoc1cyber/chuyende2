import 'package:flutter/material.dart';

/// Stub (mobile/desktop): không dùng — [WatchPlayerSurface] chỉ build widget này khi `kIsWeb`.
class WatchWebEmbed extends StatelessWidget {
  const WatchWebEmbed({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
