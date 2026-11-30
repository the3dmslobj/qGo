import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/widgets/keyboard_dismiss.dart';

void main() {
  Widget app({required Widget body}) => MaterialApp(
    actions: kAppActions,
    scrollBehavior: kAppScrollBehavior,
    home: Scaffold(body: body),
  );

  bool fieldHasFocus(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

  testWidgets('tapping outside a text field closes the keyboard', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      app(
        body: Column(
          children: [
            const TextField(),
            const SizedBox(height: 200),
            TextButton(onPressed: () => taps++, child: const Text('Go')),
          ],
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(fieldHasFocus(tester), isTrue);
    expect(tester.testTextInput.isVisible, isTrue);

    // Empty space.
    await tester.tapAt(const Offset(400, 150));
    await tester.pump();
    expect(fieldHasFocus(tester), isFalse);
    expect(tester.testTextInput.isVisible, isFalse);

    // A button still gets its tap while the field is focused.
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.tap(find.text('Go'));
    await tester.pump();
    expect(taps, 1);
    expect(fieldHasFocus(tester), isFalse);
  });

  testWidgets('tapping inside the field keeps the keyboard open', (
    tester,
  ) async {
    await tester.pumpWidget(app(body: const Center(child: TextField())));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(fieldHasFocus(tester), isTrue);
  });

  testWidgets('scrolling closes the keyboard', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      app(
        body: ListView(
          children: [
            TextField(focusNode: focus),
            for (var i = 0; i < 30; i++) ListTile(title: Text('Row $i')),
          ],
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focus.hasFocus, isTrue);

    await tester.drag(find.text('Row 5'), const Offset(0, -300));
    await tester.pump();
    expect(focus.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
  });
}
