import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/app_router.dart';
import 'push_messaging.dart';
import 'push_providers.dart';

/// App-wide messenger, so pushes can show a banner over any screen.
final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Shows pushes that arrive while the app is open as an in-app banner, and
/// opens the right screen when a notification is tapped.
class PushListener extends ConsumerStatefulWidget {
  const PushListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PushListener> createState() => _PushListenerState();
}

class _PushListenerState extends ConsumerState<PushListener> {
  final _subs = <StreamSubscription<PushMessage>>[];

  @override
  void initState() {
    super.initState();
    final push = ref.read(pushMessagingProvider);
    if (push == null) return;
    _subs
      ..add(push.onForegroundMessage.listen(_showBanner))
      ..add(push.onOpenedApp.listen(_open));
    unawaited(
      push.initialMessage().then((m) {
        if (m != null) _open(m);
      }, onError: (Object _) {}),
    );
  }

  @override
  void dispose() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  GoRouter get _router => ref.read(appRouterProvider);

  void _open(PushMessage message) {
    final route = message.route;
    // The router's role guard still applies, e.g. a staff link opened after
    // switching to a student account lands on the student home.
    if (route != null) _router.go(route);
  }

  void _showBanner(PushMessage message) {
    final title = message.title;
    final body = message.body;
    if (title == null && body == null) return;
    final route = message.route;
    rootScaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null)
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ?(body == null ? null : Text(body)),
            ],
          ),
          action: route == null
              ? null
              : SnackBarAction(
                  label: 'View',
                  onPressed: () => _router.go(route),
                ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
