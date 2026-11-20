import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repository.dart';
import '../data/profile_repository.dart';
import '../domain/auth_gate.dart';
import '../domain/profile.dart';

part 'auth_providers.g.dart';

@Riverpod(keepAlive: true)
Stream<Session?> authSession(Ref ref) =>
    ref.watch(authRepositoryProvider).sessionChanges();

/// The signed-in user's id, or null. Changes only on sign-in / sign-out, so
/// watchers don't rebuild on every token refresh.
@Riverpod(keepAlive: true)
String? currentUserId(Ref ref) =>
    ref.watch(authSessionProvider.select((s) => s.value?.user.id));

@Riverpod(keepAlive: true)
Stream<Profile?> currentProfile(Ref ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(profileRepositoryProvider).watch(uid);
}

/// Combines session + profile into one routing decision.
@Riverpod(keepAlive: true)
AuthGate authGate(Ref ref) {
  final session = ref.watch(authSessionProvider);
  if (!session.hasValue && !session.hasError) return const GateLoading();
  if (session.value == null) return const GateSignedOut();

  final profile = ref.watch(currentProfileProvider);
  if (profile.hasValue) {
    final p = profile.value;
    return p == null ? const GateProfileError('missing_profile') : GateReady(p);
  }
  if (profile.hasError) return GateProfileError(profile.error!);
  return const GateLoading();
}

@riverpod
Future<String?> stallName(Ref ref, String stallId) =>
    ref.watch(profileRepositoryProvider).stallName(stallId);
