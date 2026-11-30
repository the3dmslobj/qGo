import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/push/push_providers.dart';
import '../data/auth_repository.dart';
import '../data/profile_repository.dart';

part 'auth_controller.g.dart';

/// Holds the in-flight state of auth actions (loading / error) for the UI.
/// Navigation is never done here: the router reacts to the session itself.
@riverpod
class AuthController extends _$AuthController {
  @override
  FutureOr<void> build() {}

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<bool> signInWithGoogle() => _run(_repo.signInWithGoogle);

  Future<bool> signInWithEmail(String email, String password) => _run(() async {
    await _repo.signInWithEmail(email: email, password: password);
    return true;
  });

  /// Returns the sign-up result, or null on error.
  Future<SignUpResult?> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    SignUpResult? result;
    final ok = await _run(() async {
      result = await _repo.signUpWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      return true;
    });
    return ok ? result : null;
  }

  Future<bool> joinStall(String code) => _run(() async {
    await ref.read(profileRepositoryProvider).joinStall(code);
    return true;
  });

  Future<void> signOut() {
    // Read dependencies before any await: callers only `read` this provider,
    // so it can be disposed mid-flight, and a disposed Ref throws.
    final push = ref.read(pushSyncProvider.notifier);
    final repo = _repo;
    return _run(() async {
      // While still signed in: stop this device getting this account's pushes.
      await push.unregister();
      await repo.signOut();
      return true;
    });
  }

  void clearError() {
    if (state.hasError) state = const AsyncData(null);
  }

  /// Runs [action], exposing loading/error via [state].
  /// Returns whatever [action] returned, or false on error.
  Future<bool> _run(Future<bool> Function() action) async {
    state = const AsyncLoading();
    try {
      final ok = await action();
      if (ref.mounted) state = const AsyncData(null);
      return ok;
    } catch (e, st) {
      if (ref.mounted) state = AsyncError(e, st);
      return false;
    }
  }
}
