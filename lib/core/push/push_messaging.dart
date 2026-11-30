import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../config/env.dart';

/// A push message, reduced to what the app uses.
@immutable
class PushMessage {
  const PushMessage({this.title, this.body, this.data = const {}});

  final String? title;
  final String? body;
  final Map<String, String> data;

  /// In-app path to open, e.g. `/s/orders/<id>`. Only qGo's own areas are
  /// accepted, so a malformed message can't send the app somewhere odd.
  String? get route {
    final r = data['route'];
    if (r == null) return null;
    final ok = r.startsWith('/s/') || r.startsWith('/staff/');
    return ok && !r.contains('..') ? r : null;
  }
}

/// What the app needs from Firebase Cloud Messaging, behind an interface so
/// tests (and builds without Firebase) never touch Firebase.
abstract interface class PushMessaging {
  /// Asks the user for permission. Returns true if notifications may show.
  Future<bool> requestPermission();

  Future<String?> getToken();

  Stream<String> get onTokenRefresh;

  /// Messages that arrive while the app is open.
  Stream<PushMessage> get onForegroundMessage;

  /// The user tapped a notification while the app was in the background.
  Stream<PushMessage> get onOpenedApp;

  /// The notification the app was launched from, if any.
  Future<PushMessage?> initialMessage();

  /// Invalidates this device's token, e.g. on sign-out.
  Future<void> deleteToken();
}

/// Starts Firebase for push, or returns null when it isn't configured
/// (no Firebase values in env.json) or the platform isn't supported.
Future<PushMessaging?> initPush() async {
  final options = _options();
  if (options == null) return null;
  try {
    await Firebase.initializeApp(options: options);
    final messaging = FirebaseMessaging.instance;
    // On iOS, show nothing extra while the app is open: the app shows its
    // own in-app banner instead.
    await messaging.setForegroundNotificationPresentationOptions();
    return _FirebasePushMessaging(messaging);
  } on Object catch (e) {
    debugPrint('Push disabled: $e');
    return null;
  }
}

FirebaseOptions? _options() {
  if (kIsWeb ||
      Env.firebaseProjectId.isEmpty ||
      Env.firebaseMessagingSenderId.isEmpty) {
    return null;
  }
  final (apiKey, appId) = switch (defaultTargetPlatform) {
    TargetPlatform.android => (
      Env.firebaseAndroidApiKey,
      Env.firebaseAndroidAppId,
    ),
    TargetPlatform.iOS => (Env.firebaseIosApiKey, Env.firebaseIosAppId),
    _ => ('', ''),
  };
  if (apiKey.isEmpty || appId.isEmpty) return null;
  return FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: Env.firebaseMessagingSenderId,
    projectId: Env.firebaseProjectId,
    iosBundleId: defaultTargetPlatform == TargetPlatform.iOS
        ? 'app.qgo.qgo'
        : null,
  );
}

// firebase_messaging 17 deprecates getToken / onTokenRefresh / deleteToken in
// favour of register() / onRegistered, which hand out Firebase Installation
// IDs for a newer direct-send mode. The notify-order Edge Function sends
// through the HTTP v1 API's `message.token`, which takes classic registration
// tokens, so this adapter keeps the token calls. Revisit together with the
// Edge Function if the old calls are removed.
// ignore_for_file: deprecated_member_use
class _FirebasePushMessaging implements PushMessaging {
  _FirebasePushMessaging(this._messaging);

  final FirebaseMessaging _messaging;

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> getToken() => _messaging.getToken();

  @override
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<PushMessage> get onForegroundMessage =>
      FirebaseMessaging.onMessage.map(_convert);

  @override
  Stream<PushMessage> get onOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp.map(_convert);

  @override
  Future<PushMessage?> initialMessage() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _convert(message);
  }

  @override
  Future<void> deleteToken() => _messaging.deleteToken();

  static PushMessage _convert(RemoteMessage m) => PushMessage(
    title: m.notification?.title,
    body: m.notification?.body,
    data: {for (final e in m.data.entries) e.key: '${e.value}'},
  );
}
