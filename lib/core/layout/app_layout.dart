import 'package:flutter/material.dart';

/// Giới hạn chiều ngang nội dung (tránh bị “giãn” xấu trên màn hình ultrawide).
abstract final class AppLayout {
  static const double maxContentWidth = 1320;

  static EdgeInsets pagePaddingForWidth(double width) {
    if (width < 360) return const EdgeInsets.symmetric(horizontal: 12);
    if (width < 600) return const EdgeInsets.symmetric(horizontal: 16);
    if (width < 900) return const EdgeInsets.symmetric(horizontal: 20);
    return const EdgeInsets.symmetric(horizontal: 24);
  }

  /// Phone / tablet / desktop — để chọn số cột, kiểu hero, v.v.
  static AppBreakpoint breakpoint(double width) {
    if (width < 600) return AppBreakpoint.phone;
    if (width < 900) return AppBreakpoint.tablet;
    return AppBreakpoint.desktop;
  }
}

enum AppBreakpoint { phone, tablet, desktop }

extension AppBreakpointX on AppBreakpoint {
  bool get isPhone => this == AppBreakpoint.phone;
  bool get isTablet => this == AppBreakpoint.tablet;
  bool get isDesktop => this == AppBreakpoint.desktop;
}

/// Căn giữa và giới hạn max width (dùng cho trang, header/footer).
class AppMaxWidth extends StatelessWidget {
  const AppMaxWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
        child: child,
      ),
    );
  }
}
