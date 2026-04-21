import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Phân trang dạng nút tròn (theo Stitch danh sách phim).
class EditorialPaginationBar extends StatelessWidget {
  const EditorialPaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPage,
  });

  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPage;

  List<dynamic> _slots() {
    final t = totalPages;
    final c = currentPage;
    if (t <= 1) return [];
    if (t <= 7) {
      return List.generate(t, (i) => i + 1);
    }
    final pages = <int>{1, t, c, c - 1, c + 1, c - 2, c + 2};
    pages.removeWhere((p) => p < 1 || p > t);
    final sorted = pages.toList()..sort();
    final out = <dynamic>[];
    for (var i = 0; i < sorted.length; i++) {
      if (i > 0 && sorted[i] - sorted[i - 1] > 1) out.add(null);
      out.add(sorted[i]);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1) return const SizedBox.shrink();
    final slots = _slots();
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 4,
      runSpacing: 8,
      children: [
        _RoundNav(
          icon: Icons.chevron_left_rounded,
          enabled: currentPage > 1,
          onTap: () => onPage(currentPage - 1),
        ),
        ...slots.map((e) {
          if (e == null) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                '…',
                style: TextStyle(color: AppTheme.onSurface.withValues(alpha: 0.35)),
              ),
            );
          }
          final p = e as int;
          final sel = p == currentPage;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Material(
              color: sel ? AppTheme.primary : Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: sel ? null : () => onPage(p),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: Text(
                      '$p',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: sel ? Colors.white : AppTheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
        _RoundNav(
          icon: Icons.chevron_right_rounded,
          enabled: currentPage < totalPages,
          onTap: () => onPage(currentPage + 1),
        ),
      ],
    );
  }
}

class _RoundNav extends StatelessWidget {
  const _RoundNav({required this.icon, required this.enabled, required this.onTap});

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF5F3F3),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            color: enabled ? AppTheme.onSurface.withValues(alpha: 0.45) : AppTheme.onSurface.withValues(alpha: 0.2),
          ),
        ),
      ),
    );
  }
}
