import 'package:flutter/material.dart';

import '../../core/layout/app_layout.dart';
import '../../core/theme/app_theme.dart';

/// Footer nhiều cột — dùng chung cuối trang (đặt trong [EditorialScaffold] hoặc tự xếp layout).
class EditorialFooter extends StatelessWidget {
  const EditorialFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final small = w < 720;
    final hPad = AppLayout.pagePaddingForWidth(w).left;
    return Container(
      color: AppTheme.surfaceContainer,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 28, hPad, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: small
                    ? const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _FooterBrand(),
                          SizedBox(height: 20),
                          _FooterNewsletter(),
                          SizedBox(height: 16),
                          _FooterLinks(),
                        ],
                      )
                    : const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 2, child: _FooterBrand()),
                          Expanded(child: _FooterCol(title: 'Danh mục', links: ['Hành động', 'Viễn tưởng', 'Tâm lý'])),
                          Expanded(child: _FooterCol(title: 'Hỗ trợ', links: ['Liên hệ', 'Điều khoản', 'Quyền riêng tư'])),
                          Expanded(child: _FooterNewsletter()),
                        ],
                      ),
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0x0D000000)),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 14),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: small
                    ? Column(
                        children: [
                          Text(
                            '© 2024 The Editorial Stream. Một sản phẩm của Digital Curator.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: AppTheme.onSurface.withValues(alpha: 0.4)),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 16,
                            children: [
                              TextButton(onPressed: () {}, child: const Text('Facebook')),
                              TextButton(onPressed: () {}, child: const Text('Instagram')),
                              TextButton(onPressed: () {}, child: const Text('Twitter')),
                            ],
                          ),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              '© 2024 The Editorial Stream. Một sản phẩm của Digital Curator.',
                              style: TextStyle(fontSize: 12, color: AppTheme.onSurface.withValues(alpha: 0.4)),
                              maxLines: 3,
                            ),
                          ),
                          Wrap(
                            spacing: 4,
                            children: [
                              TextButton(onPressed: () {}, child: const Text('Facebook')),
                              TextButton(onPressed: () {}, child: const Text('Instagram')),
                              TextButton(onPressed: () {}, child: const Text('Twitter')),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterBrand extends StatelessWidget {
  const _FooterBrand();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'The Editorial Stream',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        Text(
          'Nền tảng xem phim chất lượng cao với phong cách biên tập chuyên nghiệp, mang lại cái nhìn sâu sắc về điện ảnh. Dữ liệu từ VSMOV API.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.onSurface.withValues(alpha: 0.6),
                height: 1.5,
              ),
        ),
      ],
    );
  }
}

class _FooterNewsletter extends StatefulWidget {
  const _FooterNewsletter();

  @override
  State<_FooterNewsletter> createState() => _FooterNewsletterState();
}

class _FooterNewsletterState extends State<_FooterNewsletter> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Bản tin', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Text(
          'Nhận thông báo về những bộ phim mới nhất.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.onSurface.withValues(alpha: 0.6)),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'Email của bạn',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  style: const TextStyle(fontSize: 12),
                  onSubmitted: (_) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Cảm ơn bạn — tính năng bản tin sẽ sớm kết nối backend.')),
                    );
                  },
                ),
              ),
              FilledButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã ghi nhận email (demo).')),
                  );
                },
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
                child: const Text('Đăng ký'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FooterCol extends StatelessWidget {
  const _FooterCol({required this.title, required this.links});

  final String title;
  final List<String> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        const SizedBox(height: 12),
        ...links.map(
          (l) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(l, style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.9), fontSize: 13)),
          ),
        ),
      ],
    );
  }
}

class _FooterLinks extends StatelessWidget {
  const _FooterLinks();

  @override
  Widget build(BuildContext context) {
    return const _FooterCol(title: 'Liên kết nhanh', links: ['Khám phá', 'Tìm kiếm', 'Diễn viên']);
  }
}
