import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/core/widgets/reconnecting_banner.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
import 'package:qgo/features/slots/domain/slot.dart';
import 'package:qgo/features/slots/presentation/slot_providers.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:qgo/features/stalls/presentation/stall_providers.dart';
import 'package:qgo/features/stalls/presentation/stalls_screen.dart';

const _open = Stall(
  id: 'a',
  name: 'Noodle Bar',
  description: 'Boat noodles',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
  prepMinutes: 10,
);
const _paused = Stall(
  id: 'b',
  name: 'Krapow & Rice',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
  paused: true,
);
const _closed = Stall(
  id: 'c',
  name: 'Late Opener',
  openFrom: ClockTime(13, 0),
  openUntil: ClockTime(16, 0),
);

const _booked = Stall(
  id: 'd',
  name: 'Som Tam Station',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
);

Slot _slot(String stallId, int hour, int minute, {int booked = 0}) => Slot(
  id: '$stallId-$hour$minute',
  stallId: stallId,
  slotTime: DateTime(2026, 12, 1, hour, minute),
  capacity: 8,
  booked: booked,
);

Widget _app(
  Stream<List<Stall>> stalls, {
  ThemeMode mode = ThemeMode.light,
  List<Slot> slots = const [],
  Stream<List<Slot>>? slotStream,
}) => ProviderScope(
  retry: (_, _) => null,
  overrides: [
    currentUserIdProvider.overrideWithValue('student-1'),
    stallsProvider.overrideWith((ref) => stalls),
    todaySlotsProvider.overrideWith((ref) => slotStream ?? Stream.value(slots)),
    clockProvider.overrideWith(
      (ref) => Stream.value(DateTime(2026, 12, 1, 12, 31)),
    ),
  ],
  child: MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: mode,
    home: const StallsScreen(),
  ),
);

void main() {
  testWidgets('shows load badge and earliest pickup for open stalls', (
    tester,
  ) async {
    await tester.pumpWidget(_app(Stream.value([_open])));
    await tester.pump();

    expect(find.text('Noodle Bar'), findsOneWidget);
    expect(find.text('Quiet'), findsOneWidget);
    expect(find.text('Earliest pickup 12:50'), findsOneWidget);
  });

  testWidgets('with slots, earliest pickup is the first slot with room', (
    tester,
  ) async {
    // 12:31 + 10 minutes prep: 12:40 is too soon, 12:50 is full.
    await tester.pumpWidget(
      _app(
        Stream.value([_open]),
        slots: [
          _slot('a', 12, 40),
          _slot('a', 12, 50, booked: 8),
          _slot('a', 13, 0, booked: 6),
          _slot('a', 13, 10),
        ],
      ),
    );
    await tester.pump();

    expect(find.text('Earliest pickup 13:00'), findsOneWidget);
    // Next hour (12:40, 12:50, 13:00, 13:10): 18 of 32 places left.
    expect(find.text('Quiet'), findsOneWidget);
  });

  testWidgets('the load badge comes from how full the next hour is', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Stream.value([_open]),
        slots: [
          _slot('a', 12, 50, booked: 8),
          _slot('a', 13, 0, booked: 6),
          _slot('a', 13, 10, booked: 4),
        ],
      ),
    );
    await tester.pump();

    // 6 of 24 places left in the next hour: 25%.
    expect(find.text('Busy'), findsOneWidget);
    expect(find.text('Earliest pickup 13:00'), findsOneWidget);
  });

  testWidgets('a stall whose remaining slots are all full says so', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Stream.value([_open, _booked]),
        slots: [
          _slot('a', 12, 50),
          // A slot too soon to pick doesn't count, even with room.
          _slot('d', 12, 40),
          _slot('d', 12, 50, booked: 8),
          _slot('d', 13, 0, booked: 8),
        ],
      ),
    );
    await tester.pump();

    expect(find.text('Full today'), findsOneWidget);
    expect(find.text('Every pickup time today is taken.'), findsOneWidget);
    // The other stall is unaffected.
    expect(find.text('Earliest pickup 12:50'), findsOneWidget);
  });

  testWidgets('paused and closed stalls say so', (tester) async {
    await tester.pumpWidget(_app(Stream.value([_paused, _closed])));
    await tester.pump();

    expect(find.text('Not taking orders'), findsOneWidget);
    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('Opens 13:00'), findsOneWidget);
    expect(find.textContaining('Earliest pickup'), findsNothing);
  });

  testWidgets('shows skeleton cards while loading', (tester) async {
    await tester.pumpWidget(_app(const Stream.empty()));

    expect(find.bySemanticsLabel('Loading stalls'), findsOneWidget);
  });

  testWidgets('empty list shows the empty state', (tester) async {
    await tester.pumpWidget(_app(Stream.value([])));
    await tester.pump();

    expect(find.text('No stalls open right now'), findsOneWidget);
  });

  testWidgets('errors show a friendly message and retry', (tester) async {
    await tester.pumpWidget(
      _app(Stream.error(const SocketException('offline'))),
    );
    await tester.pump();

    expect(find.textContaining('offline'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  group('dropped connection', () {
    testWidgets('keeps the stalls under a Reconnecting banner', (tester) async {
      final stalls = StreamController<List<Stall>>.broadcast();
      addTearDown(stalls.close);
      await tester.pumpWidget(_app(stalls.stream));
      stalls.add([_open, _paused]);
      await tester.pump();
      expect(find.byType(ReconnectingBanner), findsNothing);

      stalls.addError(const SocketException('offline'));
      await tester.pump();

      expect(find.byType(ReconnectingBanner), findsOneWidget);
      expect(find.text('Reconnecting…'), findsOneWidget);
      expect(find.text('Noodle Bar'), findsOneWidget);
      expect(find.text('Krapow & Rice'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      expect(
        tester.getTopLeft(find.byType(ReconnectingBanner)).dy,
        lessThan(tester.getTopLeft(find.text('Noodle Bar')).dy),
      );

      stalls.add([_open]);
      await tester.pump();
      expect(find.byType(ReconnectingBanner), findsNothing);
    });

    testWidgets('a dropped slots stream also shows the banner', (tester) async {
      final slots = StreamController<List<Slot>>.broadcast();
      addTearDown(slots.close);
      await tester.pumpWidget(
        _app(Stream.value([_open]), slotStream: slots.stream),
      );
      slots.add([_slot('a', 13, 0)]);
      await tester.pump();
      expect(find.text('Earliest pickup 13:00'), findsOneWidget);

      slots.addError(const SocketException('offline'));
      await tester.pump();

      expect(find.byType(ReconnectingBanner), findsOneWidget);
      expect(find.text('Earliest pickup 13:00'), findsOneWidget);
    });

    testWidgets('an error before any data keeps the error state', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(Stream.error(const SocketException('offline'))),
      );
      await tester.pump();

      expect(find.byType(ReconnectingBanner), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  testWidgets('long names and 2× text fit 360×800 without overflowing', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const longName =
        'Grandma Somchai’s Original Boat Noodles & Crispy Pork Kitchen';
    const longDescription =
        'Slow-simmered broth, hand-pulled noodles, crispy pork belly and '
        'a secret chilli paste from the family recipe book.';
    expect(longName.length, greaterThanOrEqualTo(60));

    await tester.pumpWidget(
      _app(
        Stream.value([
          _open.copyWith(name: longName, description: longDescription),
          _paused.copyWith(name: longName),
          _closed.copyWith(name: longName),
          _booked.copyWith(name: longName),
        ]),
        slots: [_slot('d', 12, 50, booked: 8)],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (var i = 0; i < 10; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Full today'), findsOneWidget);
  });

  testWidgets('meets accessibility guidelines in light and dark mode', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      await tester.pumpWidget(
        _app(
          Stream.value([_open, _paused, _closed, _booked]),
          mode: mode,
          slots: [_slot('d', 12, 50, booked: 8)],
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }
    handle.dispose();
  });
}
