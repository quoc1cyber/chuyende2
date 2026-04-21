import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/auth/auth_controller.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/remote/vsmov_api_client.dart';
import 'data/repositories/account_repository.dart';
import 'data/repositories/vsmov_repository.dart';
import 'features/home/controllers/home_controller.dart';

class XemphimApp extends StatelessWidget {
  const XemphimApp({
    super.key,
    required this.apiClient,
    required this.repository,
  });

  final VsmovApiClient apiClient;
  final VsmovRepository repository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<VsmovApiClient>.value(value: apiClient),
        Provider<VsmovRepository>.value(value: repository),
        Provider(create: (_) => AccountRepository()),
        ChangeNotifierProvider(
          create: (c) {
            final home = HomeController(c.read<VsmovRepository>());
            home.load();
            return home;
          },
        ),
        ChangeNotifierProvider(
          create: (c) => AuthController(c.read<AccountRepository>()),
        ),
      ],
      child: MaterialApp.router(
        title: 'The Editorial Stream',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: appRouter,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: mq.textScaler.clamp(
                minScaleFactor: 0.85,
                maxScaleFactor: 1.2,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
