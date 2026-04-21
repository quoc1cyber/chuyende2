import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/layout/app_layout.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import 'auth_dialog.dart';

/// Ngưỡng: dưới đây dùng menu dưới + icon tìm kiếm (điện thoại / cửa sổ hẹp).
const double _kNavCompactBreakpoint = 720;

/// Đường dẫn có phải trang chủ không (dùng cho nút Quay lại & [PopScope]).
bool editorialPathIsHome(String path) => path == '/' || path.isEmpty;

/// Quay lại: ưu tiên [Navigator] stack (sau [push]); nếu không — điều hướng theo route hiện tại.
void editorialNavigateBack(BuildContext context) {
  if (context.canPop()) {
    context.pop();
    return;
  }
  final uri = GoRouterState.of(context).uri;
  final path = uri.path;

  if (path.startsWith('/watch/')) {
    final slug = path.substring('/watch/'.length).split('/').first;
    if (slug.isNotEmpty) {
      context.go(AppRoutes.movieDetail(slug));
      return;
    }
  }
  if (path.startsWith('/actors')) {
    final movie = uri.queryParameters['movie'];
    if (movie != null && movie.isNotEmpty) {
      context.go(AppRoutes.movieDetail(movie));
      return;
    }
  }
  context.go(AppRoutes.home);
}

/// Thanh điều hướng editorial — dùng chung (bọc trong [PreferredSize] khi dùng làm `AppBar`).
class EditorialNavBar extends StatelessWidget {
  const EditorialNavBar({super.key, this.currentPath});

  /// Nếu null, lấy từ [GoRouterState].
  final String? currentPath;

  @override
  Widget build(BuildContext context) {
    final path = currentPath ?? GoRouterState.of(context).uri.path;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Material(
          color: AppTheme.surface.withValues(alpha: 0.88),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final pad = AppLayout.pagePaddingForWidth(w);
                    if (w < _kNavCompactBreakpoint) {
                      return _NavBarCompact(
                        path: path,
                        horizontalPad: pad.left,
                        showBack: !editorialPathIsHome(path),
                      );
                    }
                    return _NavBarWide(
                      path: path,
                      horizontalPad: pad.left,
                      showBack: !editorialPathIsHome(path),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static bool _homeActive(String currentPath) => currentPath == '/' || currentPath.isEmpty;
  static bool _exploreActive(String currentPath) =>
      currentPath.startsWith('/explore') || currentPath.startsWith('/search');
  static bool _actorsActive(String currentPath) => currentPath.startsWith('/actors');

  static void openMobileMenu(BuildContext context, String path) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: const Text('Trang chủ'),
                selected: _homeActive(path),
                onTap: () {
                  Navigator.pop(ctx);
                  context.go(AppRoutes.home);
                },
              ),
              ListTile(
                leading: const Icon(Icons.explore_outlined),
                title: const Text('Khám phá'),
                selected: _exploreActive(path),
                onTap: () {
                  Navigator.pop(ctx);
                  context.go(AppRoutes.explore);
                },
              ),
              ListTile(
                leading: const Icon(Icons.people_outline),
                title: const Text('Diễn viên'),
                selected: _actorsActive(path),
                onTap: () {
                  Navigator.pop(ctx);
                  context.go(AppRoutes.actors);
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.search_rounded),
                title: const Text('Tìm kiếm phim'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.go(AppRoutes.search);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NavBarCompact extends StatelessWidget {
  const _NavBarCompact({
    required this.path,
    required this.horizontalPad,
    required this.showBack,
  });

  final String path;
  final double horizontalPad;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPad, 6, horizontalPad, 6),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              tooltip: 'Quay lại',
              icon: const Icon(Icons.arrow_back_rounded),
              color: AppTheme.onSurface,
              onPressed: () => editorialNavigateBack(context),
            ),
          IconButton(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu_rounded),
            color: AppTheme.onSurface,
            onPressed: () => EditorialNavBar.openMobileMenu(context, path),
          ),
          Expanded(
            child: TextButton(
              onPressed: () => context.go(AppRoutes.home),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'The Editorial Stream',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(fontSize: 15),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tìm kiếm',
            icon: const Icon(Icons.search_rounded),
            color: AppTheme.onSurfaceVariant,
            onPressed: () => context.go(AppRoutes.search),
          ),
          IconButton(
            tooltip: 'Thông báo',
            icon: const Icon(Icons.notifications_outlined),
            color: AppTheme.onSurfaceVariant,
            onPressed: () {},
          ),
          const _NavAuthButton(),
        ],
      ),
    );
  }
}

class _NavBarWide extends StatelessWidget {
  const _NavBarWide({
    required this.path,
    required this.horizontalPad,
    required this.showBack,
  });

  final String path;
  final double horizontalPad;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).appBarTheme.titleTextStyle;
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPad, 8, horizontalPad, 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showBack) ...[
              IconButton(
                tooltip: 'Quay lại',
                icon: const Icon(Icons.arrow_back_rounded),
                color: AppTheme.onSurface,
                onPressed: () => editorialNavigateBack(context),
              ),
              const SizedBox(width: 4),
            ],
            TextButton(
              onPressed: () => context.go(AppRoutes.home),
              child: Text(
                'The Editorial Stream',
                style: titleStyle,
              ),
            ),
            const SizedBox(width: 12),
            EditorialNavLink(
              label: 'Trang Chủ',
              active: EditorialNavBar._homeActive(path),
              onTap: () => context.go(AppRoutes.home),
              compact: false,
            ),
            EditorialNavLink(
              label: 'Khám Phá',
              active: EditorialNavBar._exploreActive(path),
              onTap: () => context.go(AppRoutes.explore),
              compact: false,
            ),
            EditorialNavLink(
              label: 'Diễn Viên',
              active: EditorialNavBar._actorsActive(path),
              onTap: () => context.go(AppRoutes.actors),
              compact: false,
            ),
            const SizedBox(width: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 140, maxWidth: 280),
              child: SizedBox(
                height: 42,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Tìm kiếm phim...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor: AppTheme.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onSubmitted: (_) => context.go(AppRoutes.search),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              color: AppTheme.onSurfaceVariant,
              onPressed: () {},
            ),
            const _NavAuthButton(),
          ],
        ),
      ),
    );
  }
}

class _NavAuthButton extends StatelessWidget {
  const _NavAuthButton();

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        final letter = !auth.isLoggedIn
            ? '?'
            : (auth.user!.hoTen != null && auth.user!.hoTen!.trim().isNotEmpty
                ? auth.user!.hoTen!.trim()[0].toUpperCase()
                : auth.user!.email[0].toUpperCase());
        final avatar = CircleAvatar(
          radius: 18,
          backgroundColor: AppTheme.primary.withValues(alpha: 0.2),
          child: Text(
            letter,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),
        );
        if (!auth.isLoggedIn) {
          return IconButton(
            onPressed: () => showAuthDialog(context),
            icon: avatar,
          );
        }
        return PopupMenuButton<String>(
          offset: const Offset(0, 40),
          child: avatar,
          itemBuilder: (context) => [
            PopupMenuItem(
              enabled: false,
              child: Text(auth.user!.email, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            const PopupMenuItem(value: 'out', child: Text('Đăng xuất')),
          ],
          onSelected: (v) {
            if (v == 'out') auth.logout();
          },
        );
      },
    );
  }
}

class EditorialNavLink extends StatelessWidget {
  const EditorialNavLink({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final h = compact ? 4.0 : 8.0;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: h),
      child: TextButton(
        onPressed: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppTheme.primary : AppTheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            if (active)
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: AppTheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
