import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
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

Widget _app(Stream<List<Stall>> stalls, {ThemeMode mode = ThemeMode.light}) =>
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        currentUserIdProvider.overrideWithValue('student-1'),
        stallsProvider.overrideWith((ref) => stalls),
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

  testWidgets('meets accessibility guidelines in light and dark mode', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      await tester.pumpWidget(
        _app(Stream.value([_open, _paused, _closed]), mode: mode),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }
    handle.dispose();
  });
}
