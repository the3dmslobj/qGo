import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/push/push_listener.dart';
import 'package:qgo/core/push/push_messaging.dart';
import 'package:qgo/core/push/push_providers.dart';
import 'package:qgo/core/router/app_router.dart';
import 'package:qgo/features/auth/data/profile_repository.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';

class _MockProfiles extends Mock implements ProfileRepository {}

class _FakePush implements PushMessaging {
  String? token = 'token-1';
  bool permissionAsked = false;
  int deletes = 0;
  final refresh = StreamController<String>.broadcast();
  final foreground = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();
  PushMessage? initial;

  @override
  Future<bool> requestPermission() async => permissionAsked = true;

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => refresh.stream;

  @override
  Stream<PushMessage> get onForegroundMessage => foreground.stream;

  @override
  Stream<PushMessage> get onOpenedApp => opened.stream;

  @override
  Future<PushMessage?> initialMessage() async => initial;

  @override
  Future<void> deleteToken() async => deletes++;
}

void main() {
  group('PushMessage.route', () {
    test('accepts qGo paths only', () {
      expect(
        const PushMessage(data: {'route': '/s/orders/o1'}).route,
        '/s/orders/o1',
      );
      expect(
        const PushMessage(data: {'route': '/staff/board/orders/o1'}).route,
        '/staff/board/orders/o1',
      );
      expect(const PushMessage(data: {'route': 'https://x.y'}).route, isNull);
      expect(const PushMessage(data: {'route': '/s/../x'}).route, isNull);
      expect(const PushMessage().route, isNull);
    });
  });

  group('PushSync', () {
    late _MockProfiles profiles;
    late _FakePush push;

    setUp(() {
      profiles = _MockProfiles();
      push = _FakePush();
      when(() => profiles.updateFcmToken(any(), any()))
          .thenAnswer((_) async {});
    });

    ProviderContainer container({String? uid = 'u1', PushMessaging? p}) {
      final c = ProviderContainer(
        overrides: [
          currentUserIdProvider.overrideWithValue(uid),
          pushMessagingProvider.overrideWithValue(p),
          profileRepositoryProvider.overrideWithValue(profiles),
        ],
      );
      addTearDown(c.dispose);
      c.listen(pushSyncProvider, (_, _) {});
      return c;
    }

    test('saves the token after sign-in', () async {
      container(p: push);
      await pumpEventQueue();

      expect(push.permissionAsked, isTrue);
      verify(() => profiles.updateFcmToken('u1', 'token-1')).called(1);
    });

    test('a refreshed token is saved too', () async {
      container(p: push);
      await pumpEventQueue();
      push.refresh.add('token-2');
      await pumpEventQueue();

      verify(() => profiles.updateFcmToken('u1', 'token-2')).called(1);
    });

    test('unregister clears the token and deletes it on the device', () async {
      final c = container(p: push);
      await pumpEventQueue();
      await c.read(pushSyncProvider.notifier).unregister();

      verify(() => profiles.updateFcmToken('u1', null)).called(1);
      expect(push.deletes, 1);

      // After unregistering, refreshes are no longer saved.
      push.refresh.add('token-3');
      await pumpEventQueue();
      verifyNever(() => profiles.updateFcmToken('u1', 'token-3'));
    });

    test('signed out or no Firebase: nothing happens', () async {
      container(uid: null, p: push);
      container(p: null);
      await pumpEventQueue();

      expect(push.permissionAsked, isFalse);
      verifyNever(() => profiles.updateFcmToken(any(), any()));
    });

    test('a failing save never throws', () async {
      when(() => profiles.updateFcmToken(any(), any()))
          .thenThrow(Exception('offline'));
      final c = container(p: push);
      await pumpEventQueue();
      await c.read(pushSyncProvider.notifier).unregister();
      // Reaching here without an exception is the test.
    });
  });

  group('PushListener', () {
    late _FakePush push;

    setUp(() => push = _FakePush());

    Widget app() {
      final router = GoRouter(
        initialLocation: '/s/home',
        routes: [
          GoRoute(
            path: '/s/home',
            builder: (_, _) => const Scaffold(body: Text('Home')),
          ),
          GoRoute(
            path: '/s/orders/:id',
            builder: (_, s) =>
                Scaffold(body: Text('Order ${s.pathParameters['id']}')),
          ),
        ],
      );
      return ProviderScope(
        overrides: [
          pushMessagingProvider.overrideWithValue(push),
          appRouterProvider.overrideWithValue(router),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          scaffoldMessengerKey: rootScaffoldMessengerKey,
          builder: (context, child) => PushListener(child: child!),
        ),
      );
    }

    const ready = PushMessage(
      title: 'Your order is ready',
      body: '#A042 is ready at Noodle Bar.',
      data: {'route': '/s/orders/o1'},
    );

    testWidgets('a push while the app is open shows a banner', (tester) async {
      await tester.pumpWidget(app());
      push.foreground.add(ready);
      await tester.pumpAndSettle();

      expect(find.text('Your order is ready'), findsOneWidget);
      expect(find.text('#A042 is ready at Noodle Bar.'), findsOneWidget);

      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      expect(find.text('Order o1'), findsOneWidget);
    });

    testWidgets('tapping a notification opens its screen', (tester) async {
      await tester.pumpWidget(app());
      push.opened.add(ready);
      await tester.pumpAndSettle();

      expect(find.text('Order o1'), findsOneWidget);
    });

    testWidgets('launching from a notification opens its screen', (
      tester,
    ) async {
      push.initial = ready;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      expect(find.text('Order o1'), findsOneWidget);
    });

    testWidgets('a push with an unknown route stays put', (tester) async {
      await tester.pumpWidget(app());
      push.opened.add(const PushMessage(data: {'route': 'https://evil'}));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
    });
  });
}
