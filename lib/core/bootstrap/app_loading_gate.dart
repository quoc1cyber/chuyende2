import 'package:flutter/material.dart';

import '../../data/local/account_storage.dart';
import '../../data/remote/vsmov_api_client.dart';
import '../../data/repositories/vsmov_repository.dart';
import '../theme/app_theme.dart';
import '../webview_platform_init.dart';
import '../../app.dart';

/// Hiển thị màn splash khi khởi tạo + làm nóng API; sau đó mở [XemphimApp] với một [VsmovRepository] dùng chung (cache giữa các trang).
class AppLoadingGate extends StatefulWidget {
  const AppLoadingGate({super.key});

  @override
  State<AppLoadingGate> createState() => _AppLoadingGateState();
}

class _AppLoadingGateState extends State<AppLoadingGate> {
  VsmovApiClient? _client;
  VsmovRepository? _repo;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    registerWebViewPlatformIfNeeded();
    await initAccountStorage();
    final client = VsmovApiClient();
    final repo = VsmovRepository(client);
    await repo.warmBootstrap();
    if (!mounted) return;
    setState(() {
      _client = client;
      _repo = repo;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_client == null || _repo == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const _SplashBody(),
      );
    }
    return XemphimApp(apiClient: _client!, repository: _repo!);
  }
}

class _SplashBody extends StatelessWidget {
  const _SplashBody();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'The Editorial Stream',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
              ),
              const SizedBox(height: 28),
              const SizedBox(
                width: 36,
                height: 36,
                child: CircularProgressIndicator(
                  color: AppTheme.primary,
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Đang kết nối dữ liệu…',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.onSurfaceVariant.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
