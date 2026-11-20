import 'profile.dart';

/// Everything the router needs to decide where a user may go.
sealed class AuthGate {
  const AuthGate();
}

/// Session or profile still loading (app start, right after sign-in).
final class GateLoading extends AuthGate {
  const GateLoading();
}

final class GateSignedOut extends AuthGate {
  const GateSignedOut();
}

/// Signed in, but the profile couldn't be loaded (offline, missing row).
final class GateProfileError extends AuthGate {
  const GateProfileError(this.error);
  final Object error;
}

final class GateReady extends AuthGate {
  const GateReady(this.profile);
  final Profile profile;

  UserRole get role => profile.isStaff ? UserRole.staff : UserRole.student;
}
