import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../core/network/network_monitor.dart';
import '../core/providers/app_state.dart';
import '../shared/components/status_views.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class IrisAiApp extends ConsumerWidget {
  const IrisAiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final onlineAsync = ref.watch(isOnlineProvider);

    return legacy_provider.ChangeNotifierProvider(
      create: (_) => AppState(),
      child: MaterialApp.router(
        title: 'IRIS AI — Construction Operating System',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: router,
        builder: (context, child) {
          final isOffline = onlineAsync.asData?.value == false;
          return Column(
            children: [
              if (isOffline)
                const Material(
                  type: MaterialType.transparency,
                  child: SafeArea(bottom: false, child: AppOfflineBanner()),
                ),
              Expanded(child: child ?? const SizedBox.shrink()),
            ],
          );
        },
      ),
    );
  }
}

