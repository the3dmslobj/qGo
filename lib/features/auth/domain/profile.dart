import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile.freezed.dart';
part 'profile.g.dart';

enum UserRole {
  student,
  staff;

  String get label => switch (this) {
    UserRole.student => 'Student',
    UserRole.staff => 'Stall staff',
  };
}

/// Row in `public.profiles`. Created automatically by a database trigger on
/// sign-up; `role` and `stall_id` can only change via the `join_stall` RPC.
@freezed
abstract class Profile with _$Profile {
  const factory Profile({
    required String id,
    @Default(UserRole.student) UserRole role,
    String? displayName,
    String? stallId,
    String? fcmToken,
  }) = _Profile;

  const Profile._();

  factory Profile.fromJson(Map<String, dynamic> json) =>
      _$ProfileFromJson(json);

  bool get isStaff => role == UserRole.staff && stallId != null;

  /// First letters of up to two words, for avatars.
  String get initials {
    final parts = (displayName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2);
    final letters = parts.map((p) => p[0].toUpperCase()).join();
    return letters.isEmpty ? '?' : letters;
  }
}
