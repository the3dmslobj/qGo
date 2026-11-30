import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/widgets/state_views.dart';
import 'package:qgo/features/auth/data/profile_repository.dart';
import 'package:qgo/features/auth/presentation/join_staff_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockProfiles extends Mock implements ProfileRepository {}

class _Join {
  _Join(this.tester);

  final WidgetTester tester;
  final profiles = _MockProfiles();
  final platformCalls = <MethodCall>[];

  List<Object?> get haptics => [
    for (final c in platformCalls)
      if (c.method == 'HapticFeedback.vibrate') c.arguments,
  ];

  Future<void> open() async {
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
        overrides: [profileRepositoryProvider.overrideWithValue(profiles)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const JoinStaffScreen(),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> submit(String code) async {
    await tester.enterText(find.byType(TextFormField), code);
    await tester.tap(find.text('Join stall'));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('joining gives a light haptic tap', (tester) async {
    final join = _Join(tester);
    when(() => join.profiles.joinStall(any())).thenAnswer((_) async {});
    await join.open();

    await join.submit('abcde12345');

    verify(() => join.profiles.joinStall('ABCDE12345')).called(1);
    expect(join.haptics, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('a rejected code shows why, without a haptic', (tester) async {
    final join = _Join(tester);
    when(() => join.profiles.joinStall(any())).thenAnswer(
      (_) async => throw const PostgrestException(message: 'invalid_code'),
    );
    await join.open();

    await join.submit('ABCDE12345');

    expect(find.byType(ErrorBanner), findsOneWidget);
    expect(join.haptics, isEmpty);
  });

  testWidgets('an invalid code is caught before the server, read out with '
      'its field', (tester) async {
    final handle = tester.ensureSemantics();
    final join = _Join(tester);
    await join.open();

    await join.submit('ABC');

    verifyNever(() => join.profiles.joinStall(any()));
    expect(join.haptics, isEmpty);
    // The field's label and its error are both in its semantics.
    expect(
      tester.getSemantics(find.byType(EditableText)),
      isSemantics(
        label: 'Invite code',
        hint: 'Codes are 10 characters long',
        isTextField: true,
        validationResult: SemanticsValidationResult.invalid,
      ),
    );
    handle.dispose();
  });
}
