import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/router/role_redirect.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/features/auth/domain/auth_gate.dart';
import 'package:qgo/features/auth/domain/profile.dart';

void main() {
  const student = GateReady(Profile(id: 'u1'));
  const staff = GateReady(
    Profile(id: 'u2', role: UserRole.staff, stallId: 'stall-1'),
  );

  group('loading / errors', () {
    test('loading always goes to splash', () {
      expect(
        resolveRedirect(const GateLoading(), Routes.studentHome),
        Routes.splash,
      );
      expect(resolveRedirect(const GateLoading(), Routes.splash), isNull);
    });

    test('profile error stays on splash (it shows retry)', () {
      expect(
        resolveRedirect(const GateProfileError('x'), Routes.staffBoard),
        Routes.splash,
      );
    });
  });

  group('signed out', () {
    test('any route goes to sign-in', () {
      for (final loc in [
        Routes.splash,
        Routes.studentHome,
        Routes.staffBoard,
      ]) {
        expect(resolveRedirect(const GateSignedOut(), loc), Routes.signIn);
      }
    });

    test('sign-in itself is allowed', () {
      expect(resolveRedirect(const GateSignedOut(), Routes.signIn), isNull);
    });
  });

  group('student', () {
    test('lands on student home after sign-in or splash', () {
      expect(resolveRedirect(student, Routes.signIn), Routes.studentHome);
      expect(resolveRedirect(student, Routes.splash), Routes.studentHome);
    });

    test('can reach nested student routes', () {
      expect(resolveRedirect(student, Routes.joinStaff), isNull);
      expect(resolveRedirect(student, Routes.studentOrders), isNull);
    });

    test('is blocked from every staff route', () {
      expect(resolveRedirect(student, Routes.staffBoard), Routes.studentHome);
      expect(
        resolveRedirect(student, Routes.staffSettings),
        Routes.studentHome,
      );
    });

    test('bare root redirects to home', () {
      expect(resolveRedirect(student, Routes.studentRoot), Routes.studentHome);
    });
  });

  group('staff', () {
    test('lands on the board', () {
      expect(resolveRedirect(staff, Routes.signIn), Routes.staffBoard);
    });

    test('is blocked from student routes, including join-staff', () {
      expect(resolveRedirect(staff, Routes.studentHome), Routes.staffBoard);
      expect(resolveRedirect(staff, Routes.joinStaff), Routes.staffBoard);
    });

    test('can reach staff routes', () {
      expect(resolveRedirect(staff, Routes.staffMenu), isNull);
    });

    test('"/s" prefix does not match "/staff" (and vice versa)', () {
      // Guard against naive startsWith checks.
      expect(resolveRedirect(student, '/staff/board'), Routes.studentHome);
      expect(resolveRedirect(staff, '/s/home'), Routes.staffBoard);
    });
  });

  test('a staff role without a stall is treated as a student', () {
    const broken = GateReady(Profile(id: 'u3', role: UserRole.staff));
    expect(resolveRedirect(broken, Routes.staffBoard), Routes.studentHome);
  });
}
