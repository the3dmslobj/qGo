import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/features/staff/data/staff_repository.dart';
import 'package:qgo/features/staff/domain/staff_errors.dart';
import 'package:qgo/features/staff/domain/staff_invite.dart';
import 'package:qgo/features/staff/presentation/staff_providers.dart';
import 'package:qgo/features/staff/presentation/widgets/invite_codes_section.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockRepo extends Mock implements StaffRepository {}

StaffInvite _invite(String code) =>
    StaffInvite(code: code, createdAt: DateTime(2026, 12, 1));

void main() {
  group('invite code rules', () {
    test('normalising upper-cases and drops spaces and dashes', () {
      expect(normalizeInviteCode(' ndlb-ar 2468 '), 'NDLBAR2468');
    });

    test('valid codes have no problem', () {
      expect(inviteCodeProblem('NDLBAR2468'), isNull);
      expect(inviteCodeProblem('ndlb ar24-68'), isNull);
    });

    test('look-alike characters are named', () {
      final problem = inviteCodeProblem('NOODLE2026')!;
      expect(problem, contains('Not allowed: O 0'));
    });

    test('wrong length says how long it is', () {
      expect(inviteCodeProblem('ABC234'), contains('this one has 6'));
      expect(inviteCodeProblem(''), contains('random one'));
    });

    test('server codes read as sentences', () {
      String msg(String code) =>
          staffErrorMessage(PostgrestException(message: code));
      expect(
        msg('invite_taken'),
        'That code is already used. Try another one.',
      );
      expect(msg('too_many_invites'), contains('20 active codes'));
      expect(msg('invalid_invite_format'), contains('without I, O, 0 or 1'));
    });
  });

  group('invite codes section', () {
    late _MockRepo repo;
    late List<StaffInvite> codes;
    late List<String> clipboard;

    setUp(() {
      repo = _MockRepo();
      codes = [_invite('NDLBAR2468')];
      clipboard = [];
      when(() => repo.listInvites()).thenAnswer((_) async => [...codes]);
    });

    Future<void> open(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(412, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            staffStallIdProvider.overrideWithValue('s1'),
            staffRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: ListView(children: const [InviteCodesSection()]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('lists the stall’s active codes', (tester) async {
      codes = [_invite('NDLBAR2468'), _invite('KMGQRX7FHT')];
      await open(tester);
      expect(find.text('NDLBAR2468'), findsOneWidget);
      expect(find.text('KMGQRX7FHT'), findsOneWidget);
      expect(find.byKey(const Key('invites-empty')), findsNothing);
    });

    testWidgets('says when there are no codes', (tester) async {
      codes = [];
      await open(tester);
      expect(find.text('No active codes yet.'), findsOneWidget);
    });

    testWidgets('copy puts the code on the clipboard', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('copy-NDLBAR2468')));
      await tester.pumpAndSettle();
      expect(clipboard, ['NDLBAR2468']);
      expect(find.text('Copied NDLBAR2468'), findsOneWidget);
    });

    testWidgets('a random code is added and the list refreshes', (
      tester,
    ) async {
      await open(tester);
      when(() => repo.createInvite()).thenAnswer((_) async {
        codes.insert(0, _invite('PQRS234XYZ'));
        return 'PQRS234XYZ';
      });

      await tester.tap(find.byKey(const Key('invite-random')));
      await tester.pumpAndSettle();

      verify(() => repo.createInvite()).called(1);
      expect(find.text('PQRS234XYZ'), findsOneWidget);
      expect(find.text('Code PQRS234XYZ added'), findsOneWidget);
    });

    testWidgets('a chosen code is checked as you type, then added', (
      tester,
    ) async {
      await open(tester);
      when(() => repo.createInvite(code: any(named: 'code')))
          .thenAnswer((inv) async {
            final code = inv.namedArguments[#code] as String;
            codes.insert(0, _invite(code));
            return code;
          });

      await tester.tap(find.byKey(const Key('invite-custom')));
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('invite-code-field'));

      // Too short: nothing is sent.
      await tester.enterText(field, 'abc');
      await tester.tap(find.byKey(const Key('create-invite')));
      await tester.pumpAndSettle();
      expect(find.textContaining('this one has 3'), findsOneWidget);
      verifyNever(() => repo.createInvite(code: any(named: 'code')));

      // Lower case with a space is accepted and normalised.
      await tester.enterText(field, 'ndlb ar2479');
      await tester.pumpAndSettle();
      expect(find.text('NDLB AR2479'), findsOneWidget);
      await tester.tap(find.byKey(const Key('create-invite')));
      await tester.pumpAndSettle();

      verify(() => repo.createInvite(code: 'NDLBAR2479')).called(1);
      expect(find.text('Choose a code'), findsOneWidget); // the button
      expect(find.byKey(const Key('invite-code-field')), findsNothing);
      expect(find.text('NDLBAR2479'), findsOneWidget);
    });

    testWidgets('a code that is already used keeps the dialog open', (
      tester,
    ) async {
      await open(tester);
      when(() => repo.createInvite(code: any(named: 'code')))
          .thenThrow(const PostgrestException(message: 'invite_taken'));

      await tester.tap(find.byKey(const Key('invite-custom')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('invite-code-field')),
        'NDLBAR2468',
      );
      await tester.tap(find.byKey(const Key('create-invite')));
      await tester.pumpAndSettle();

      expect(
        find.text('That code is already used. Try another one.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('invite-code-field')), findsOneWidget);
    });

    testWidgets('turning a code off asks first', (tester) async {
      await open(tester);
      when(() => repo.revokeInvite(any())).thenAnswer((_) async {
        codes.clear();
      });

      await tester.tap(find.byKey(const Key('turn-off-NDLBAR2468')));
      await tester.pumpAndSettle();
      expect(find.text('Turn off NDLBAR2468?'), findsOneWidget);
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();
      verifyNever(() => repo.revokeInvite(any()));

      await tester.tap(find.byKey(const Key('turn-off-NDLBAR2468')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-turn-off-invite')));
      await tester.pumpAndSettle();

      verify(() => repo.revokeInvite('NDLBAR2468')).called(1);
      expect(find.text('No active codes yet.'), findsOneWidget);
      expect(find.text('NDLBAR2468 turned off'), findsOneWidget);
    });
  });
}
