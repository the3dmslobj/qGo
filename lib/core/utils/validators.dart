/// Form validators. Return `null` when valid, else a user-facing message.
abstract final class Validators {
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email';
    if (!_email.hasMatch(v)) return 'Enter a valid email, like name@uni.ac.th';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter your password';
    if (v.length < 8) return 'Use at least 8 characters';
    return null;
  }

  static String? displayName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your name';
    if (v.length > 40) return 'Keep it under 40 characters';
    return null;
  }

  /// Staff invite codes: 10 chars from an unambiguous alphabet.
  static String? inviteCode(String? value) {
    final v = normalizeInviteCode(value ?? '');
    if (v.isEmpty) return 'Enter the code from your stall manager';
    if (v.length != 10) return 'Codes are 10 characters long';
    return null;
  }

  static String normalizeInviteCode(String raw) =>
      raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
}
