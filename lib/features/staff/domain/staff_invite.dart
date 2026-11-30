import 'package:flutter/foundation.dart';

/// An active invite code for the staff member's stall. Someone who enters it
/// under Profile → Join as stall staff becomes staff of this stall.
@immutable
class StaffInvite {
  const StaffInvite({required this.code, required this.createdAt});

  factory StaffInvite.fromJson(Map<String, dynamic> json) => StaffInvite(
    code: json['code'] as String,
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
  );

  final String code;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      other is StaffInvite &&
      other.code == code &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(code, createdAt);
}

/// Length of every invite code.
const kInviteCodeLength = 10;

/// Characters a code may use: A–Z and 2–9 without the look-alikes I, O, 0
/// and 1. Matches the `staff_invites` check constraint.
const kInviteCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Upper-cases [input] and drops spaces and dashes, the same way the
/// database does (`normalize_invite_code`).
String normalizeInviteCode(String input) =>
    input.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

/// Why [input] can't be an invite code, or null if it can.
String? inviteCodeProblem(String input) {
  final code = normalizeInviteCode(input);
  if (code.isEmpty) return 'Type a code, or use a random one.';
  final bad = code.split('').where((c) => !kInviteCodeAlphabet.contains(c));
  if (bad.isNotEmpty) {
    final shown = bad.toSet().join(' ');
    return 'Use letters and the digits 2–9. Not allowed: $shown '
        '(I, O, 0 and 1 are left out because they look alike).';
  }
  if (code.length != kInviteCodeLength) {
    return 'Codes are exactly $kInviteCodeLength characters '
        '(this one has ${code.length}).';
  }
  return null;
}
