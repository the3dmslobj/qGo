import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/widgets/tone_chip.dart';
import 'package:qgo/features/staff/data/staff_repository.dart';
import 'package:qgo/features/staff/presentation/menu_control_screen.dart';
import 'package:qgo/features/staff/presentation/staff_providers.dart';
import 'package:qgo/features/stalls/domain/menu_item.dart';
import 'package:qgo/features/stalls/presentation/stall_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockRepo extends Mock implements StaffRepository {}

const _rice = MenuItem(
  id: 'rice',
  stallId: 's1',
  name: 'Khao Man Gai',
  priceCents: 4500,
  category: 'Rice',
  sortOrder: 1,
);
const _fried = MenuItem(
  id: 'fried',
  stallId: 's1',
  name: 'Fried Chicken Rice',
  priceCents: 5000,
  category: 'Rice',
  sortOrder: 2,
);
const _soup = MenuItem(
  id: 'soup',
  stallId: 's1',
  name: 'Soup',
  priceCents: 1500,
  category: 'Sides',
  sortOrder: 3,
  available: false,
);
const _menu = [_rice, _fried, _soup];

Finder _tile(String id) => find.byKey(ValueKey('dish-$id'));

class _Harness {
  _Harness(this.tester);

  final WidgetTester tester;
  final repo = _MockRepo();
  final menu = StreamController<List<MenuItem>>.broadcast();

  Future<void> open({
    String? stallId = 's1',
    List<MenuItem>? initial = _menu,
    ThemeMode mode = ThemeMode.light,
  }) async {
    tester.view
      ..physicalSize = const Size(412, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(menu.close);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          staffStallIdProvider.overrideWithValue(stallId),
          stallMenuProvider('s1').overrideWith((ref) => menu.stream),
          staffRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: const StaffMenuScreen(),
        ),
      ),
    );
    await tester.pump();
    if (initial != null) await push(initial);
  }

  Future<void> push(List<MenuItem> items) async {
    menu.add(items);
    await tester.pumpAndSettle();
  }

  void answer(Future<void> Function() result) {
    when(() => repo.setItemAvailable(any(), available: any(named: 'available')))
        .thenAnswer((_) => result());
  }

  SwitchListTile tile(String id) => tester.widget<SwitchListTile>(
    find.descendant(of: _tile(id), matching: find.byType(SwitchListTile)),
  );

  bool soldOutChip(String id) => tester.any(
    find.descendant(of: _tile(id), matching: find.text('Sold out')),
  );
}

void main() {
  testWidgets('dishes are grouped by category with headers', (tester) async {
    final h = _Harness(tester);
    await h.open();

    expect(find.text('Menu'), findsOneWidget);
    expect(
      find.text(
        'Switch a dish off when it runs out. '
        'Students see “Sold out” straight away.',
      ),
      findsOneWidget,
    );
    // Category kickers show in capitals and read out in normal case.
    expect(find.text('RICE'), findsOneWidget);
    expect(find.text('SIDES'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNWidgets(3));

    // Headers are announced as headings.
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('RICE')),
      matchesSemantics(label: 'Rice', isHeader: true),
    );
    handle.dispose();

    // Order: Rice header, its two dishes, then Sides and the soup.
    double y(Finder f) => tester.getTopLeft(f).dy;
    expect(y(find.text('RICE')), lessThan(y(_tile('rice'))));
    expect(y(_tile('rice')), lessThan(y(_tile('fried'))));
    expect(y(_tile('fried')), lessThan(y(find.text('SIDES'))));
    expect(y(find.text('SIDES')), lessThan(y(_tile('soup'))));

    expect(find.text('฿45'), findsOneWidget);
    expect(find.text('฿50'), findsOneWidget);
    expect(find.text('฿15'), findsOneWidget);
  });

  testWidgets('a sold-out dish shows the chip and an off switch', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.open();

    expect(h.tile('soup').value, isFalse);
    expect(h.soldOutChip('soup'), isTrue);
    expect(find.byType(ToneChip), findsOneWidget);

    expect(h.tile('rice').value, isTrue);
    expect(h.soldOutChip('rice'), isFalse);
    expect(h.tile('rice').minTileHeight, greaterThanOrEqualTo(64));
    expect(tester.getSize(_tile('rice')).height, greaterThanOrEqualTo(64));
  });

  testWidgets('switching a dish off saves it and shows it at once', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.open();
    final reply = Completer<void>();
    h.answer(() => reply.future);

    await tester.tap(_tile('rice'));
    await tester.pump();

    verify(() => h.repo.setItemAvailable('rice', available: false)).called(1);
    // Shown straight away, and the switch is locked while saving.
    expect(h.tile('rice').value, isFalse);
    expect(h.soldOutChip('rice'), isTrue);
    expect(h.tile('rice').onChanged, isNull);
    expect(h.tile('fried').onChanged, isNotNull);

    reply.complete();
    await tester.pumpAndSettle();
    // Saved but the live menu hasn't caught up yet: keep showing it off.
    expect(h.tile('rice').value, isFalse);
    expect(h.tile('rice').onChanged, isNotNull);

    // An unrelated update that still has the old value doesn't flip it back.
    await h.push([_rice, _fried.copyWith(priceCents: 5500), _soup]);
    expect(h.tile('rice').value, isFalse);

    await h.push([_rice.copyWith(available: false), _fried, _soup]);
    expect(h.tile('rice').value, isFalse);
    expect(h.soldOutChip('rice'), isTrue);

    // Once caught up, the live menu is in charge again.
    await h.push(_menu);
    expect(h.tile('rice').value, isTrue);
    expect(h.soldOutChip('rice'), isFalse);
  });

  testWidgets('switching a sold-out dish back on sends available: true', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.open();
    h.answer(() async {});

    await tester.tap(_tile('soup'));
    await tester.pumpAndSettle();

    verify(() => h.repo.setItemAvailable('soup', available: true)).called(1);
    expect(h.tile('soup').value, isTrue);
    expect(h.soldOutChip('soup'), isFalse);
  });

  testWidgets('a failed save reverts the switch and shows why', (tester) async {
    final h = _Harness(tester);
    await h.open();
    final reply = Completer<void>();
    h.answer(() => reply.future);

    await tester.tap(_tile('rice'));
    await tester.pump();
    expect(h.tile('rice').value, isFalse);

    reply.completeError(const PostgrestException(message: 'not_staff'));
    await tester.pumpAndSettle();

    expect(h.tile('rice').value, isTrue);
    expect(h.soldOutChip('rice'), isFalse);
    expect(h.tile('rice').onChanged, isNotNull);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text('Only stall staff can do this.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('staff without a stall see a message', (tester) async {
    final h = _Harness(tester);
    await h.open(stallId: null, initial: null);

    expect(find.text('You’re not linked to a stall'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNothing);
  });

  testWidgets('an empty menu explains where to add dishes', (tester) async {
    final h = _Harness(tester);
    await h.open(initial: const []);

    expect(find.text('No dishes yet'), findsOneWidget);
    expect(find.text('Add dishes in the Supabase dashboard.'), findsOneWidget);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('menu meets accessibility guidelines (${mode.name})', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = _Harness(tester);
      await h.open(mode: mode);
      expect(find.byType(SwitchListTile), findsNWidgets(3));

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
