import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme/app_icons.dart';
import 'app.dart';
import 'core/config/env.dart';
import 'core/push/push_messaging.dart';
import 'core/push/push_providers.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_controller.dart';
import 'core/widgets/state_views.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!Env.isConfigured) {
    runApp(const _MissingConfigApp());
    return;
  }

  final prefs = await SharedPreferences.getInstance();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );
  // Null when Firebase isn't set up: push is off, everything else works.
  final push = await initPush();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        pushMessagingProvider.overrideWithValue(push),
      ],
      child: const QgoApp(),
    ),
  );
}

/// Shown when the app was started without `--dart-define-from-file=env.json`.
class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const Scaffold(
        body: SafeArea(
          child: EmptyState(
            icon: PhosphorIconsRegular.gearSix,
            title: 'qGo isn’t configured',
            message:
                'Copy env.example.json to env.json, fill in your Supabase '
                'URL and publishable key, then run:\n\n'
                'flutter run --dart-define-from-file=env.json',
          ),
        ),
      ),
    );
  }
}
