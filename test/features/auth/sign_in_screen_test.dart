import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/features/auth/presentation/sign_in_screen.dart';

Widget _app({ThemeMode mode = ThemeMode.light}) => ProviderScope(
  child: MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: mode,
    home: const SignInScreen(),
  ),
);

void main() {
  testWidgets('shows Google and email options', (tester) async {
    await tester.pumpWidget(_app());

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('University email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    // Name is only asked for when creating an account.
    expect(find.text('Your name'), findsNothing);
  });

  testWidgets('validates before calling the server', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();

    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('create-account mode adds the name field', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.text('Create account').first);
    await tester.pumpAndSettle();

    expect(find.text('Your name'), findsOneWidget);
    expect(find.text('At least 8 characters'), findsOneWidget);
  });

  testWidgets('main buttons meet the 48dp tap target', (tester) async {
    await tester.pumpWidget(_app());

    final google = tester.getSize(
      find.widgetWithText(OutlinedButton, 'Continue with Google'),
    );
    final submit = tester.getSize(find.widgetWithText(FilledButton, 'Sign in'));
    expect(google.height, greaterThanOrEqualTo(48));
    expect(submit.height, greaterThanOrEqualTo(48));
  });

  testWidgets('passes Flutter accessibility guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app());

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });

  testWidgets('dark mode text contrast meets WCAG AA', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(mode: ThemeMode.dark));

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });

  testWidgets('errors stay on their own field when switching modes', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.tap(find.text('Create account').first);
    await tester.pumpAndSettle();

    final nameField = find.byKey(const ValueKey('name'));
    final emailField = find.byKey(const ValueKey('email'));
    expect(
      find.descendant(of: nameField, matching: find.text('Enter your email')),
      findsNothing,
    );
    expect(
      find.descendant(of: emailField, matching: find.text('Enter your email')),
      findsOneWidget,
    );
  });
}
