import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/utils/validators.dart';

void main() {
  group('email', () {
    test('accepts normal addresses', () {
      expect(Validators.email('a.b@uni.ac.th'), isNull);
      expect(Validators.email('  name@kmutt.ac.th  '), isNull);
    });

    test('rejects empty and malformed', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('no-at-sign'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
      expect(Validators.email('a b@c.com'), isNotNull);
    });
  });

  test('password needs 8+ chars', () {
    expect(Validators.password('1234567'), isNotNull);
    expect(Validators.password('12345678'), isNull);
  });

  group('invite code', () {
    test('normalizes case, spaces and dashes', () {
      expect(Validators.normalizeInviteCode('abcde-12345'), 'ABCDE12345');
      expect(Validators.normalizeInviteCode(' ab cd e1 2345 '), 'ABCDE12345');
    });

    test('must be exactly 10 characters', () {
      expect(Validators.inviteCode('ABCDE1234'), isNotNull);
      expect(Validators.inviteCode('ABCDE12345'), isNull);
      expect(Validators.inviteCode(''), isNotNull);
    });
  });

  test('display name required and capped', () {
    expect(Validators.displayName('  '), isNotNull);
    expect(Validators.displayName('Ploy'), isNull);
    expect(Validators.displayName('x' * 41), isNotNull);
  });
}
