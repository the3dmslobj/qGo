import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/theme/app_icons.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/theme/status_colors.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/staff/data/staff_repository.dart';
import 'package:qgo/features/staff/presentation/scan_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockRepo extends Mock implements StaffRepository {}

Order _collected(String no, {String? customer}) => Order(
  id: 'o-$no',
  orderNo: no,
  stallId: 's1',
  slotId: 'slot-1',
  slotTime: DateTime(2026, 12, 1, 12, 30),
  status: OrderStatus.collected,
  totalCents: 9000,
  qrToken: 'qr-$no',
  customerName: customer,
);

const _hint = 'Point at the student’s QR code';
final _field = find.byKey(const Key('order-no-field'));
final _typedHandOver = find.byKey(const Key('typed-hand-over'));
final _resultAction = find.byKey(const Key('scan-result-action'));
final _result = find.byKey(const Key('scan-result'));

class _Scan {
  _Scan(this.tester);

  final WidgetTester tester;
  final repo = _MockRepo();

  /// The fake camera's callbacks, captured when the screen builds it.
  ValueChanged<String>? _onCode;
  void Function(Object error)? _onError;

  /// Calls to the platform channel: haptics.
  final platformCalls = <MethodCall>[];

  List<Object?> get haptics => [
    for (final c in platformCalls)
      if (c.method == 'HapticFeedback.vibrate') c.arguments,
  ];

  Future<void> open({ThemeMode mode = ThemeMode.light}) async {
    tester.view
      ..physicalSize = const Size(412, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [staffRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: StaffScanScreen(
            scannerBuilder: (context, onCode, onError) {
              _onCode = onCode;
              _onError = onError;
              return const ColoredBox(color: Color(0xFF1E1E1E));
            },
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// The camera reads [code].
  Future<void> scan(String code) async {
    _onCode!(code);
    await tester.pump();
    await tester.pump();
  }

  Future<void> cameraFails(Object error) async {
    _onError!(error);
    await tester.pump();
    await tester.pump();
  }

  void answerCollect(Future<Order> Function() result) {
    when(
      () => repo.collect(
        qrToken: any(named: 'qrToken'),
        orderNo: any(named: 'orderNo'),
      ),
    ).thenAnswer((_) => result());
  }

  void failCollect(String code, {String? details}) => answerCollect(
    () async => throw PostgrestException(message: code, details: details),
  );

  void verifyScanned(String code, int times) =>
      verify(() => repo.collect(qrToken: code, orderNo: null)).called(times);

  Color get resultColor => tester.widget<Material>(_result).color!;
}

void main() {
  group('scanning', () {
    testWidgets('a good code shows "Collected", then "Scan next" resumes', (
      tester,
    ) async {
      final scan = _Scan(tester);
      await scan.open();
      scan.answerCollect(() async => _collected('A042', customer: 'Ploy'));

      expect(find.text('Scan to hand over'), findsOneWidget);
      expect(find.text(_hint), findsOneWidget);

      await scan.scan(' qr-A042 ');
      scan.verifyScanned('qr-A042', 1);
      expect(find.text('Collected #A042'), findsOneWidget);
      expect(find.text('Ploy'), findsOneWidget);
      expect(find.byIcon(PhosphorIconsRegular.checkCircle), findsOneWidget);
      expect(find.text('Scan next'), findsOneWidget);
      expect(scan.resultColor, StatusColors.light.success.container);
      expect(scan.haptics, ['HapticFeedbackType.mediumImpact']);
      expect(
        tester.getSemantics(find.text('Collected #A042')),
        isSemantics(isLiveRegion: true, label: 'Collected #A042. Ploy'),
      );
      expect(tester.getSize(_resultAction).height, greaterThanOrEqualTo(64));

      // Another code while the result shows is ignored.
      await scan.scan('qr-A043');
      verifyNever(() => scan.repo.collect(qrToken: 'qr-A043', orderNo: null));

      await tester.tap(find.text('Scan next'));
      await tester.pump();
      expect(find.text('Collected #A042'), findsNothing);
      expect(find.text(_hint), findsOneWidget);

      scan.answerCollect(() async => _collected('A043'));
      await scan.scan('qr-A043');
      scan.verifyScanned('qr-A043', 1);
      expect(find.text('Collected #A043'), findsOneWidget);
    });

    testWidgets('a success clears itself after a few seconds', (tester) async {
      final scan = _Scan(tester);
      await scan.open();
      scan.answerCollect(() async => _collected('A042'));

      await scan.scan('qr-A042');
      expect(find.text('Collected #A042'), findsOneWidget);

      await tester.pump(kScanSuccessReset - const Duration(milliseconds: 1));
      expect(find.text('Collected #A042'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('Collected #A042'), findsNothing);
      expect(find.text(_hint), findsOneWidget);
    });

    final failures = <(String, String?, String, StatusTone)>[
      (
        'other_stall',
        null,
        'This order is for another stall.',
        StatusTone.danger,
      ),
      (
        'already_collected',
        'A042',
        '#A042 was already collected.',
        StatusTone.danger,
      ),
      ('not_ready', 'A042', '#A042 isn’t ready yet.', StatusTone.warning),
      (
        'order_not_found',
        null,
        'No order matches this code.',
        StatusTone.danger,
      ),
      ('order_cancelled', 'A042', '#A042 was cancelled.', StatusTone.danger),
      (
        'order_no_show',
        'A042',
        '#A042 was marked as not collected.',
        StatusTone.danger,
      ),
    ];
    for (final (code, details, message, tone) in failures) {
      testWidgets('"$code" shows "$message"', (tester) async {
        final scan = _Scan(tester);
        await scan.open();
        scan.failCollect(code, details: details);

        await scan.scan('qr-A042');
        expect(find.text(message), findsOneWidget);
        expect(find.text('Scan again'), findsOneWidget);
        expect(
          scan.resultColor,
          tone == StatusTone.warning
              ? StatusColors.light.warning.container
              : StatusColors.light.danger.container,
        );
        expect(scan.haptics, ['HapticFeedbackType.heavyImpact']);
        expect(
          tester.getSemantics(find.text(message)),
          isSemantics(isLiveRegion: true),
        );

        // Failures stay until staff tap.
        await tester.pump(const Duration(seconds: 10));
        expect(find.text(message), findsOneWidget);
        await tester.tap(find.text('Scan again'));
        await tester.pump();
        expect(find.text(message), findsNothing);
        expect(find.text(_hint), findsOneWidget);
      });
    }

    testWidgets('codes are ignored while a request runs', (tester) async {
      final scan = _Scan(tester);
      await scan.open();
      final reply = Completer<Order>();
      scan.answerCollect(() => reply.future);

      await scan.scan('qr-A042');
      expect(find.bySemanticsLabel('Checking the order'), findsOneWidget);
      expect(tester.widget<FilledButton>(_typedHandOver).onPressed, isNull);
      await scan.scan('qr-A043');

      reply.complete(_collected('A042'));
      await tester.pump();
      await tester.pump();
      verify(
        () => scan.repo.collect(
          qrToken: any(named: 'qrToken'),
          orderNo: any(named: 'orderNo'),
        ),
      ).called(1);
      expect(find.text('Collected #A042'), findsOneWidget);
      expect(find.bySemanticsLabel('Checking the order'), findsNothing);
    });

    testWidgets('the same code is ignored for 3 seconds', (tester) async {
      final scan = _Scan(tester);
      await scan.open();
      scan.failCollect('not_ready', details: 'A042');

      await scan.scan('qr-A042');
      await tester.tap(find.text('Scan again'));
      await tester.pump(const Duration(seconds: 1));

      // Still in front of the camera: not sent again.
      await scan.scan('qr-A042');
      scan.verifyScanned('qr-A042', 1);
      expect(find.text('#A042 isn’t ready yet.'), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      await scan.scan('qr-A042');
      scan.verifyScanned('qr-A042', 1);
      expect(find.text('#A042 isn’t ready yet.'), findsOneWidget);
    });
  });

  group('typed order number', () {
    testWidgets('sends the uppercased number and shows the result', (
      tester,
    ) async {
      final scan = _Scan(tester);
      await scan.open();
      scan.answerCollect(() async => _collected('A042', customer: 'Ploy'));

      expect(find.text('Order number'), findsOneWidget);
      expect(tester.widget<FilledButton>(_typedHandOver).onPressed, isNull);
      expect(tester.getSize(_typedHandOver).height, greaterThanOrEqualTo(64));

      await tester.enterText(_field, 'a0 42xyz');
      await tester.pump();
      // Letters and digits only, uppercased, at most 6.
      expect(tester.widget<TextField>(_field).controller!.text, 'A042XY');
      await tester.enterText(_field, 'a042');
      await tester.pump();
      expect(tester.widget<TextField>(_field).controller!.text, 'A042');

      await tester.tap(_typedHandOver);
      await tester.pump();
      await tester.pump();

      verify(() => scan.repo.collect(qrToken: null, orderNo: 'A042')).called(1);
      expect(find.text('Collected #A042'), findsOneWidget);
      expect(scan.haptics, ['HapticFeedbackType.mediumImpact']);
      expect(tester.widget<TextField>(_field).controller!.text, isEmpty);

      await tester.tap(find.text('Scan next'));
      await tester.pump();
      expect(find.text('Collected #A042'), findsNothing);
    });

    testWidgets('the keyboard "done" key hands over too; a failure keeps the '
        'text', (tester) async {
      final scan = _Scan(tester);
      await scan.open();
      scan.failCollect('not_ready', details: 'A042');

      await tester.enterText(_field, 'A042');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump();

      verify(() => scan.repo.collect(qrToken: null, orderNo: 'A042')).called(1);
      expect(find.text('#A042 isn’t ready yet.'), findsOneWidget);
      expect(scan.haptics, ['HapticFeedbackType.heavyImpact']);
      expect(tester.widget<TextField>(_field).controller!.text, 'A042');
    });
  });

  group('camera unavailable', () {
    testWidgets('permission denied: says so and focuses the number field', (
      tester,
    ) async {
      final scan = _Scan(tester);
      await scan.open();
      scan.answerCollect(() async => _collected('A042'));

      await scan.cameraFails(
        const MobileScannerException(
          errorCode: MobileScannerErrorCode.permissionDenied,
        ),
      );
      expect(
        find.text('Camera access is off. Type the order number instead.'),
        findsOneWidget,
      );
      expect(find.text(_hint), findsNothing);
      expect(tester.widget<TextField>(_field).focusNode!.hasFocus, isTrue);

      // Typing still works; the result doesn't offer to scan.
      await tester.enterText(_field, 'A042');
      await tester.pump();
      await tester.tap(_typedHandOver);
      await tester.pump();
      await tester.pump();
      expect(find.text('Collected #A042'), findsOneWidget);
      expect(find.text('Next order'), findsOneWidget);
      expect(find.text('Scan next'), findsNothing);

      // No auto-reset without a camera; "Next order" goes back to typing.
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('Collected #A042'), findsOneWidget);
      await tester.tap(find.text('Next order'));
      await tester.pump();
      expect(find.text('Collected #A042'), findsNothing);
      expect(tester.widget<TextField>(_field).focusNode!.hasFocus, isTrue);
    });

    testWidgets('any other camera error offers typing', (tester) async {
      final scan = _Scan(tester);
      await scan.open();

      await scan.cameraFails(
        const MobileScannerException(
          errorCode: MobileScannerErrorCode.unsupported,
        ),
      );
      expect(
        find.text('The camera isn’t working. Type the order number instead.'),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(_field).focusNode!.hasFocus, isTrue);
    });
  });

  testWidgets('leaving mid-result cancels the timers', (tester) async {
    final scan = _Scan(tester);
    await scan.open();
    scan.answerCollect(() async => _collected('A042'));
    await scan.scan('qr-A042');
    expect(find.text('Collected #A042'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    // No pending timers: the test would fail at the end otherwise.
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('scan screen meets accessibility guidelines (${mode.name})', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final scan = _Scan(tester);
      await scan.open(mode: mode);

      Future<void> check() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }

      await check();

      // With a number typed (enabled button, after its colour animates).
      await tester.enterText(_field, 'A042');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await check();

      // Success, warning and danger results.
      scan.answerCollect(() async => _collected('A042', customer: 'Ploy'));
      await scan.scan('qr-1');
      await check();
      expect(tester.getSize(_resultAction).height, greaterThanOrEqualTo(64));
      await tester.tap(_resultAction);
      await tester.pump();

      scan.failCollect('not_ready', details: 'A042');
      await scan.scan('qr-2');
      await check();
      await tester.tap(_resultAction);
      await tester.pump();

      scan.failCollect('other_stall');
      await scan.scan('qr-3');
      await check();
      await tester.tap(_resultAction);
      await tester.pump();

      // Camera off.
      await scan.cameraFails(
        const MobileScannerException(
          errorCode: MobileScannerErrorCode.permissionDenied,
        ),
      );
      await check();
      expect(tester.getSize(_typedHandOver).height, greaterThanOrEqualTo(64));
      handle.dispose();
    });
  }
}
