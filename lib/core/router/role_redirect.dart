import '../../features/auth/domain/auth_gate.dart';
import '../../features/auth/domain/profile.dart';
import 'routes.dart';

bool _under(String location, String root) =>
    location == root || location.startsWith('$root/');

/// Pure routing decision, kept free of Flutter so it can be unit tested.
///
/// Returns the path to redirect to, or `null` to allow [location].
String? resolveRedirect(AuthGate gate, String location) {
  switch (gate) {
    case GateLoading():
    case GateProfileError():
      // Splash shows a spinner, or the error with retry / sign-out.
      return location == Routes.splash ? null : Routes.splash;

    case GateSignedOut():
      return location == Routes.signIn ? null : Routes.signIn;

    case GateReady(:final role):
      final home = role == UserRole.staff
          ? Routes.staffBoard
          : Routes.studentHome;
      final allowedRoot = role == UserRole.staff
          ? Routes.staffRoot
          : Routes.studentRoot;
      if (_under(location, allowedRoot) && location != allowedRoot) {
        return null;
      }
      // Splash, sign-in, the bare root, or the other role's area.
      return home;
  }
}
