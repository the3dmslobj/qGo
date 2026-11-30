import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/auth/data/profile_repository.dart';
import '../../features/auth/presentation/auth_providers.dart';
import 'push_messaging.dart';

part 'push_providers.g.dart';

/// Firebase messaging, or null when push isn't set up. Overridden in
/// `main()` with the result of `initPush()`.
@Riverpod(keepAlive: true)
PushMessaging? pushMessaging(Ref ref) => null;

/// Keeps `profiles.fcm_token` in step with this device: saved after sign-in,
/// updated when Firebase rotates it, cleared on sign-out ([unregister]).
///
/// Everything here is best effort: push failing must never break sign-in.
@Riverpod(keepAlive: true)
class PushSync extends _$PushSync {
  StreamSubscription<String>? _refresh;

  @override
  void build() {
    final push = ref.watch(pushMessagingProvider);
    final uid = ref.watch(currentUserIdProvider);
    ref.onDispose(() => _refresh?.cancel());
    if (push == null || uid == null) return;
    unawaited(_register(push, uid));
  }

  Future<void> _register(PushMessaging push, String uid) async {
    final profiles = ref.read(profileRepositoryProvider);
    try {
      await push.requestPermission();
      final token = await push.getToken();
      if (token != null) await profiles.updateFcmToken(uid, token);
      await _refresh?.cancel();
      _refresh = push.onTokenRefresh.listen(
        (t) => unawaited(_save(profiles, uid, t)),
      );
    } on Object catch (e) {
      debugPrint('Push registration failed: $e');
    }
  }

  Future<void> _save(ProfileRepository profiles, String uid, String token) =>
      profiles.updateFcmToken(uid, token).catchError((Object e) {
        debugPrint('Saving push token failed: $e');
      });

  /// Call before signing out, while the session can still write the
  /// profile: stops this device getting the old account's pushes.
  Future<void> unregister() async {
    final push = ref.read(pushMessagingProvider);
    final uid = ref.read(currentUserIdProvider);
    await _refresh?.cancel();
    _refresh = null;
    try {
      if (uid != null) {
        await ref.read(profileRepositoryProvider).updateFcmToken(uid, null);
      }
      await push?.deleteToken();
    } on Object catch (e) {
      debugPrint('Clearing push token failed: $e');
    }
  }
}
