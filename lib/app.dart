import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/push/push_listener.dart';
import 'core/push/push_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_controller.dart';
import 'core/widgets/keyboard_dismiss.dart';

class QgoApp extends ConsumerWidget {
  const QgoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps this device's push token saved for whoever is signed in.
    ref.watch(pushSyncProvider);
    return MaterialApp.router(
      title: 'qGo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeControllerProvider),
      routerConfig: ref.watch(appRouterProvider),
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      actions: kAppActions,
      scrollBehavior: kAppScrollBehavior,
      builder: (context, child) =>
          PushListener(child: child ?? const SizedBox.shrink()),
    );
  }
}
