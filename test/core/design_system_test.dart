import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/theme/qgo_colors.dart';
import 'package:qgo/core/theme/status_colors.dart';
import 'package:qgo/core/widgets/action_tile.dart';
import 'package:qgo/core/widgets/app_shell.dart';
import 'package:qgo/core/widgets/cobalt_top.dart';
import 'package:qgo/core/widgets/floating_pill_nav.dart';
import 'package:qgo/core/widgets/status_dot.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('palette contrast', () {
    for (final (name, theme) in [
      ('light', AppTheme.light),
      ('dark', AppTheme.dark),
    ]) {
      final s = theme.colorScheme;
      final q = theme.extension<QgoColors>()!;
      final st = theme.extension<StatusColors>()!;

      test('$name: text pairs meet AA (4.5:1)', () {
        final pairs = {
          'text on surface': (s.onSurface, s.surface),
          'mute on surface': (q.mute, s.surface),
          'mute on soft': (q.mute, q.surfaceSoft),
          'button text on primary': (s.onPrimary, s.primary),
          'white on cobalt top': (q.onCobalt, q.cobalt),
          'cobalt-soft chip': (q.onCobaltSoft, q.cobaltSoft),
          'ink button': (q.onInk, q.ink),
          'error chip': (s.onErrorContainer, s.errorContainer),
          'success chip': (st.success.onContainer, st.success.container),
          'warning chip': (st.warning.onContainer, st.warning.container),
          'danger chip': (st.danger.onContainer, st.danger.container),
        };
        for (final MapEntry(key: label, value: (fg, bg)) in pairs.entries) {
          expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: label);
        }
      });

      test('$name: status dots stand out from the page (3:1)', () {
        for (final tone in [st.success, st.warning, st.danger]) {
          expect(_contrast(tone.base, s.surface), greaterThanOrEqualTo(3));
        }
      });
    }

    test('big text uses the serif with a sans fallback', () {
      final style = AppTheme.light.textTheme.displaySmall!;
      expect(style.fontFamily, kSerifFamily);
      expect(style.fontFamilyFallback, contains(kFontFamily));
      expect(AppTheme.light.textTheme.titleLarge!.fontFamily, kFontFamily);
    });
  });

  group('tab roots', () {
    test('the nav shows only on tab roots', () {
      const d = AppShell.studentDestinations;
      expect(isTabRoot(Routes.studentHome, d), isTrue);
      expect(isTabRoot('${Routes.studentHome}/', d), isTrue);
      expect(isTabRoot(Routes.studentOrders, d), isTrue);
      expect(isTabRoot(Routes.cart, d), isFalse);
      expect(isTabRoot(Routes.order('o1'), d), isFalse);
      expect(isTabRoot(Routes.staffBoard, d), isFalse);
      expect(isTabRoot(Routes.staffScan, AppShell.staffDestinations), isFalse);
    });
  });

  group('components', () {
    Widget app(Widget child) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: Center(child: child)),
    );

    testWidgets('floating nav: selected tab shows its label, taps select', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      int? tapped;
      await tester.pumpWidget(
        app(
          FloatingPillNav(
            destinations: [
              for (final d in AppShell.studentDestinations)
                PillNavItem(d.label, d.icon, d.selectedIcon),
            ],
            selectedIndex: 0,
            onSelected: (i) => tapped = i,
          ),
        ),
      );
      expect(find.text('Stalls'), findsOneWidget);
      expect(find.text('Orders'), findsNothing);
      expect(
        tester.getSemantics(find.byKey(const Key('nav-orders'))),
        isSemantics(label: 'Orders', isButton: true, isSelected: false),
      );
      expect(
        tester.getSemantics(find.byKey(const Key('nav-stalls'))),
        isSemantics(label: 'Stalls', isButton: true, isSelected: true),
      );
      await tester.tap(find.byKey(const Key('nav-orders')));
      expect(tapped, 1);
      expect(
        tester.getSize(find.byKey(const Key('nav-orders'))).height,
        greaterThanOrEqualTo(48),
      );
      handle.dispose();
    });

    testWidgets('action tile is a labelled button; null disables it', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        app(
          Row(
            children: [
              Expanded(
                child: ActionTile(
                  icon: Icons.add,
                  label: 'Show QR',
                  onPressed: () => taps++,
                ),
              ),
              const Expanded(
                child: ActionTile(
                  icon: Icons.add,
                  label: 'Cancel',
                  onPressed: null,
                ),
              ),
            ],
          ),
        ),
      );
      expect(find.text('SHOW QR'), findsOneWidget);
      await tester.tap(find.text('SHOW QR'));
      await tester.tap(find.text('CANCEL'));
      expect(taps, 1);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Cancel')),
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
      );
      handle.dispose();
    });

    for (final (scale, pinned) in [(1.0, true), (2.0, false)]) {
      testWidgets('cobalt top at ${scale}x text: '
          '${pinned ? 'stays put' : 'scrolls away'} as the sheet scrolls', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: CobaltTopScaffold(
              top: const Text('What’s for lunch?'),
              slivers: [
                SliverList.list(
                  children: [
                    for (var i = 0; i < 40; i++)
                      SizedBox(height: 60, child: Text('Row $i')),
                  ],
                ),
              ],
            ),
          ),
        );
        final before = tester.getTopLeft(find.text('What’s for lunch?')).dy;
        await tester.drag(find.text('Row 3'), const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(find.text('Row 3'), findsNothing);
        if (pinned) {
          expect(tester.getTopLeft(find.text('What’s for lunch?')).dy, before);
        } else {
          expect(find.text('What’s for lunch?'), findsNothing);
        }
      });
    }

    testWidgets('status dot reads as its label only', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(const StatusDot(label: 'Quiet', tone: StatusTone.success)),
      );
      expect(find.bySemanticsLabel('Quiet'), findsOneWidget);
      handle.dispose();
    });
  });
}
