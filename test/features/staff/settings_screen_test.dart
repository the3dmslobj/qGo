import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/features/staff/data/staff_repository.dart';
import 'package:qgo/features/staff/presentation/settings_screen.dart';
import 'package:qgo/features/staff/presentation/staff_providers.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockRepo extends Mock implements StaffRepository {}

const _stall = Stall(
  id: 's1',
  name: 'Khao Man Gai Corner',
  openFrom: ClockTime(10, 0),
  openUntil: ClockTime(15, 0),
);

final _pauseSwitch = find.byKey(const Key('pause-orders'));
final _banner = find.text('Orders are paused');

Finder _button(String key) => find.byKey(Key(key));

class _Harness {
  _Harness(this.tester);

  final WidgetTester tester;
  final repo = _MockRepo();

  /// What `myStallProvider` returns; read again on every rebuild.
  Stall? stall = _stall;

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  Future<void> open({
    Stall? stall = _stall,
    ThemeMode mode = ThemeMode.light,
  }) async {
    this.stall = stall;
    tester.view
      ..physicalSize = const Size(412, 1200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          staffStallIdProvider.overrideWithValue('s1'),
          myStallProvider.overrideWith((ref) async => this.stall),
          stallInvitesProvider.overrideWith((ref) async => const []),
          staffRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: const StaffSettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Simulates the live stall changing on the server.
  Future<void> serverHas(Stall next) async {
    stall = next;
    container.invalidate(myStallProvider);
    await tester.pumpAndSettle();
  }

  void answer(Future<void> Function() result) {
    when(
      () => repo.updateStall(
        any(),
        paused: any(named: 'paused'),
        prepMinutes: any(named: 'prepMinutes'),
        slotCapacity: any(named: 'slotCapacity'),
      ),
    ).thenAnswer((_) => result());
  }

  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  bool get pausedShown => tester.widget<SwitchListTile>(_pauseSwitch).value;

  String text(String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

  bool enabled(String key) =>
      tester.widget<IconButton>(_button(key)).onPressed != null;
}

void main() {
  group('pause orders', () {
    testWidgets('pausing asks first; "Keep taking orders" sends nothing', (
      tester,
    ) async {
      final h = _Harness(tester);
      await h.open();
      h.answer(() async {});

      expect(find.text('Capacity'), findsOneWidget);
      expect(find.text('Students can’t order while paused.'), findsOneWidget);
      expect(h.pausedShown, isFalse);
      expect(_banner, findsNothing);

      await h.tap(_pauseSwitch);

      expect(find.text('Pause orders?'), findsOneWidget);
      expect(
        find.text(
          'Students won’t be able to order from Khao Man Gai Corner '
          'until you resume.',
        ),
        findsOneWidget,
      );
      await h.tap(find.text('Keep taking orders'));

      expect(find.text('Pause orders?'), findsNothing);
      verifyZeroInteractions(h.repo);
      expect(h.pausedShown, isFalse);
      expect(_banner, findsNothing);
    });

    testWidgets('"Pause" sends paused: true and shows the banner', (
      tester,
    ) async {
      final h = _Harness(tester);
      await h.open();
      h.answer(() async {});

      await h.tap(_pauseSwitch);
      await h.tap(find.widgetWithText(FilledButton, 'Pause'));

      verify(() => h.repo.updateStall('s1', paused: true)).called(1);
      expect(h.pausedShown, isTrue);
      expect(_banner, findsOneWidget);

      // The live stall catches up.
      await h.serverHas(_stall.copyWith(paused: true));
      expect(h.pausedShown, isTrue);
      expect(_banner, findsOneWidget);
    });

    testWidgets('resuming sends paused: false straight away', (tester) async {
      final h = _Harness(tester);
      await h.open(stall: _stall.copyWith(paused: true));
      h.answer(() async {});

      expect(_banner, findsOneWidget);
      expect(h.pausedShown, isTrue);

      await h.tap(_pauseSwitch);

      expect(find.byType(AlertDialog), findsNothing);
      verify(() => h.repo.updateStall('s1', paused: false)).called(1);
      expect(h.pausedShown, isFalse);
      expect(_banner, findsNothing);
    });

    testWidgets('a stall paused elsewhere shows the banner live', (
      tester,
    ) async {
      final h = _Harness(tester);
      await h.open();
      expect(_banner, findsNothing);

      await h.serverHas(_stall.copyWith(paused: true));
      expect(_banner, findsOneWidget);
      expect(h.pausedShown, isTrue);
    });

    testWidgets('a failed pause reverts and shows why', (tester) async {
      final h = _Harness(tester);
      await h.open();
      h.answer(
        () async => throw const PostgrestException(message: 'not_staff'),
      );

      await h.tap(_pauseSwitch);
      await h.tap(find.widgetWithText(FilledButton, 'Pause'));

      expect(h.pausedShown, isFalse);
      expect(_banner, findsNothing);
      expect(find.text('Only stall staff can do this.'), findsOneWidget);
    });
  });

  group('orders per slot', () {
    testWidgets('+ and − send the new capacity and show it at once', (
      tester,
    ) async {
      final h = _Harness(tester);
      await h.open();
      final reply = Completer<void>();
      h.answer(() => reply.future);

      expect(h.text('capacity-value'), '8');
      expect(
        find.text(
          'Applies to pickup times from now on. Orders already booked stay.',
        ),
        findsOneWidget,
      );

      await tester.tap(_button('capacity-plus'));
      await tester.pump();

      verify(() => h.repo.updateStall('s1', slotCapacity: 9)).called(1);
      expect(h.text('capacity-value'), '9');
      // Locked while saving; the other stepper still works.
      expect(h.enabled('capacity-plus'), isFalse);
      expect(h.enabled('capacity-minus'), isFalse);
      expect(h.enabled('prep-plus'), isTrue);

      reply.complete();
      await tester.pumpAndSettle();
      expect(h.text('capacity-value'), '9');
      expect(h.enabled('capacity-plus'), isTrue);

      await h.serverHas(_stall.copyWith(slotCapacity: 9));
      expect(h.text('capacity-value'), '9');

      h.answer(() async {});
      await h.tap(_button('capacity-minus'));
      verify(() => h.repo.updateStall('s1', slotCapacity: 8)).called(1);
      expect(h.text('capacity-value'), '8');
    });

    testWidgets('stays within 1..100', (tester) async {
      final h = _Harness(tester);
      await h.open(stall: _stall.copyWith(slotCapacity: 1));
      h.answer(() async {});

      expect(h.enabled('capacity-minus'), isFalse);
      expect(h.enabled('capacity-plus'), isTrue);
      await tester.tap(_button('capacity-minus'), warnIfMissed: false);
      await tester.pumpAndSettle();
      verifyZeroInteractions(h.repo);

      await h.serverHas(_stall.copyWith(slotCapacity: 99));
      await h.tap(_button('capacity-plus'));
      verify(() => h.repo.updateStall('s1', slotCapacity: 100)).called(1);
      expect(h.text('capacity-value'), '100');
      expect(h.enabled('capacity-plus'), isFalse);
      expect(h.enabled('capacity-minus'), isTrue);
    });

    testWidgets('a failed change reverts and shows why', (tester) async {
      final h = _Harness(tester);
      await h.open();
      final reply = Completer<void>();
      h.answer(() => reply.future);

      await tester.tap(_button('capacity-plus'));
      await tester.pump();
      expect(h.text('capacity-value'), '9');

      reply.completeError(const _PlainFailure());
      await tester.pumpAndSettle();

      expect(h.text('capacity-value'), '8');
      expect(h.enabled('capacity-plus'), isTrue);
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text('Something went wrong. Please try again.'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a newer value from elsewhere wins after saving', (
      tester,
    ) async {
      final h = _Harness(tester);
      await h.open();
      h.answer(() async {});

      await h.tap(_button('capacity-plus'));
      expect(h.text('capacity-value'), '9');

      // Another staff member set 20 before our change came back.
      await h.serverHas(_stall.copyWith(slotCapacity: 20));
      expect(h.text('capacity-value'), '20');
    });
  });

  group('prep time', () {
    testWidgets('steps by 5 minutes and shows "min"', (tester) async {
      final h = _Harness(tester);
      await h.open();
      h.answer(() async {});

      expect(h.text('prep-value'), '10 min');
      expect(
        find.text('Students can’t pick a pickup time sooner than this.'),
        findsOneWidget,
      );

      await h.tap(_button('prep-plus'));
      verify(() => h.repo.updateStall('s1', prepMinutes: 15)).called(1);
      expect(h.text('prep-value'), '15 min');
    });

    testWidgets('an odd value snaps to the next multiple of 5', (tester) async {
      final h = _Harness(tester);
      await h.open(stall: _stall.copyWith(prepMinutes: 8));
      h.answer(() async {});
      expect(h.text('prep-value'), '8 min');

      await h.tap(_button('prep-plus'));
      verify(() => h.repo.updateStall('s1', prepMinutes: 10)).called(1);
      expect(h.text('prep-value'), '10 min');
    });

    testWidgets('an odd value snaps to the previous multiple of 5', (
      tester,
    ) async {
      final h = _Harness(tester);
      await h.open(stall: _stall.copyWith(prepMinutes: 8));
      h.answer(() async {});

      await h.tap(_button('prep-minus'));
      verify(() => h.repo.updateStall('s1', prepMinutes: 5)).called(1);
      expect(h.text('prep-value'), '5 min');
    });

    testWidgets('stays within 0..120', (tester) async {
      final h = _Harness(tester);
      await h.open(stall: _stall.copyWith(prepMinutes: 0));
      h.answer(() async {});

      expect(h.text('prep-value'), '0 min');
      expect(h.enabled('prep-minus'), isFalse);
      expect(h.enabled('prep-plus'), isTrue);

      await h.serverHas(_stall.copyWith(prepMinutes: 118));
      await h.tap(_button('prep-plus'));
      verify(() => h.repo.updateStall('s1', prepMinutes: 120)).called(1);
      expect(h.text('prep-value'), '120 min');
      expect(h.enabled('prep-plus'), isFalse);
      expect(h.enabled('prep-minus'), isTrue);
    });

    test('step helpers', () {
      expect(nextPrepMinutes(8), 10);
      expect(nextPrepMinutes(10), 15);
      expect(nextPrepMinutes(118), 120);
      expect(nextPrepMinutes(120), 120);
      expect(previousPrepMinutes(8), 5);
      expect(previousPrepMinutes(10), 5);
      expect(previousPrepMinutes(3), 0);
      expect(previousPrepMinutes(0), 0);
    });
  });

  group('states', () {
    testWidgets('staff without a stall see a message', (tester) async {
      final h = _Harness(tester);
      await h.open(stall: null);

      expect(find.text('You’re not linked to a stall'), findsOneWidget);
      expect(_pauseSwitch, findsNothing);
    });
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('settings meet accessibility guidelines (${mode.name})', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = _Harness(tester);
      await h.open(stall: _stall.copyWith(paused: true), mode: mode);
      expect(_banner, findsOneWidget);

      for (final key in [
        'capacity-minus',
        'capacity-plus',
        'prep-minus',
        'prep-plus',
      ]) {
        final size = tester.getSize(_button(key));
        expect(size.width, greaterThanOrEqualTo(64), reason: key);
        expect(size.height, greaterThanOrEqualTo(64), reason: key);
      }
      expect(tester.getSize(_pauseSwitch).height, greaterThanOrEqualTo(64));

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}

/// A plain failure that isn't a server code.
class _PlainFailure implements Exception {
  const _PlainFailure();
}
