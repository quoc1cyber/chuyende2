import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/app_layout.dart';
import '../../core/theme/app_theme.dart';
import 'editorial_nav_bar.dart'
    show EditorialNavBar, editorialNavigateBack, editorialPathIsHome;

/// Khung trang: [EditorialNavBar] + nội dung. Footer đặt ở **cuối nội dung cuộn** trong từng màn (không ghim đáy viewport).
class EditorialScaffold extends StatelessWidget {
  const EditorialScaffold({
    super.key,
    required this.body,
    this.title,
    this.extendBodyBehindHeader = false,
  });

  final Widget body;
  final String? title;
  final bool extendBodyBehindHeader;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final atHome = editorialPathIsHome(location);

    return PopScope(
      canPop: context.canPop() || atHome,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (!atHome) {
          editorialNavigateBack(context);
        }
      },
      child: Scaffold(
        extendBody: extendBodyBehindHeader,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(76),
          child: EditorialNavBar(currentPath: location),
        ),
        body: title != null
          ? LayoutBuilder(
              builder: (context, constraints) {
                final pad = AppLayout.pagePaddingForWidth(constraints.maxWidth);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(pad.left, 16, pad.right, 8),
                      child: Text(
                        title!,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.onSurface,
                            ),
                      ),
                    ),
                    Expanded(child: body),
                  ],
                );
              },
            )
          : body,
      ),
    );
  }
}
