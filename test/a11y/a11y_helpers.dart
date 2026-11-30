import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/theme/app_theme.dart';

/// A small phone.
const kSmallPhone = Size(360, 800);

/// Both theme modes, for `for (final mode in kModes)` loops.
const kModes = [ThemeMode.light, ThemeMode.dark];

/// Sets the system text scale to [scale] and the window to [size] for this
/// test only.
void useLargeText(
  WidgetTester tester, {
  double scale = 2,
  Size size = kSmallPhone,
}) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Records platform-channel calls (sounds and haptics) for this test.
List<MethodCall> recordPlatformCalls(WidgetTester tester) {
  final calls = <MethodCall>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    calls.add(call);
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return calls;
}

/// The haptic types in [calls], e.g. `HapticFeedbackType.lightImpact`.
List<Object?> haptics(List<MethodCall> calls) => [
  for (final c in calls)
    if (c.method == 'HapticFeedback.vibrate') c.arguments,
];

/// The app's real themes, so contrast checks see the shipped colours.
MaterialApp themedApp({required ThemeMode mode, required Widget home}) =>
    MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      home: home,
    );

/// Scrolls [scrollable] from top to bottom and back, a screenful at a time,
/// failing on any layout exception along the way.
Future<void> scrollThrough(WidgetTester tester, Finder scrollable) async {
  expect(tester.takeException(), isNull);
  final state = tester.state<ScrollableState>(scrollable);
  final viewport = state.position.viewportDimension;
  for (final down in [true, false]) {
    for (var i = 0; i < 40; i++) {
      final p = state.position;
      if (down ? p.pixels >= p.maxScrollExtent : p.pixels <= 0) break;
      await tester.drag(
        scrollable,
        Offset(0, down ? -viewport * 0.8 : viewport * 0.8),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  }
}

/// The first vertical [Scrollable] below [of] (or anywhere).
Finder verticalScrollable({Finder? of}) {
  final all = find.byWidgetPredicate(
    (w) =>
        w is Scrollable &&
        axisDirectionToAxis(w.axisDirection) == Axis.vertical,
  );
  return (of == null ? all : find.descendant(of: of, matching: all)).first;
}

/// Scrolls [target] into view and checks a tap would land on it.
Future<void> expectReachable(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsWidgets, reason: '$target is covered');
  expect(tester.takeException(), isNull);
}

/// Every [Text] on screen shows in full: no faded or ellipsized label.
///
/// [except] lists texts allowed to be cut, such as a text field's resting
/// label: Material keeps it on one line by design, it floats (smaller)
/// above the field once there's input, and screen readers get it in full.
void expectNoClippedText(
  WidgetTester tester, {
  Finder? within,
  Set<String> except = const {},
}) {
  final texts = within == null
      ? find.byType(RichText)
      : find.descendant(of: within, matching: find.byType(RichText));
  for (final element in texts.evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    if (!paragraph.attached || !paragraph.hasSize) continue;
    if (except.contains(paragraph.text.toPlainText())) continue;
    expect(
      paragraph.debugHasOverflowShader,
      isFalse,
      reason: '"${paragraph.text.toPlainText()}" is faded out',
    );
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: '"${paragraph.text.toPlainText()}" is cut short',
    );
  }
}

/// [text] (an order number, say) sits on one line, or at least gets the
/// whole [fullWidth] before it wraps: nothing beside it squeezes it.
void expectNotSqueezed(
  WidgetTester tester,
  Finder text, {
  required double fullWidth,
}) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: text, matching: find.byType(RichText)),
  );
  final oneLine =
      paragraph.getMaxIntrinsicWidth(double.infinity) <=
      paragraph.size.width + 0.5;
  expect(
    oneLine || paragraph.constraints.maxWidth >= fullWidth - 0.5,
    isTrue,
    reason:
        '"${paragraph.text.toPlainText()}" was squeezed into '
        '${paragraph.constraints.maxWidth} of $fullWidth',
  );
}

/// Tap targets, labels and text contrast for whatever is on screen.
Future<void> expectGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}
