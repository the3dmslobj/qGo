import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/supabase/supabase_providers.dart';

part 'auth_repository.g.dart';

enum SignUpResult { signedIn, needsEmailConfirmation }

/// Wraps Supabase Auth + native Google Sign-In.
class AuthRepository {
  AuthRepository(this._client, {GoogleSignIn? google})
    : _google = google ?? GoogleSignIn.instance;

  final SupabaseClient _client;
  final GoogleSignIn _google;
  Future<void>? _googleInit;

  Session? get currentSession => _client.auth.currentSession;

  /// Emits the current session immediately, then every change.
  Stream<Session?> sessionChanges() async* {
    yield _client.auth.currentSession;
    yield* _client.auth.onAuthStateChange.map((s) => s.session);
  }

  Future<void> _ensureGoogle() => _googleInit ??= _google.initialize(
    clientId:
        defaultTargetPlatform == TargetPlatform.iOS &&
            Env.googleIosClientId.isNotEmpty
        ? Env.googleIosClientId
        : null,
    serverClientId: Env.googleWebClientId,
  );

  /// Returns `false` if the user closed the Google sheet.
  Future<bool> signInWithGoogle() async {
    if (!Env.hasGoogleSignIn) {
      throw const AppException(
        'Google sign-in isn’t set up for this build yet. Use email for now.',
        code: 'google_not_configured',
      );
    }
    await _ensureGoogle();
    final GoogleSignInAccount account;
    try {
      account = await _google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      throw AppException(
        'Google sign-in failed. Please try again.',
        code: e.code.name,
      );
    }
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const AppException('Google didn’t return an ID token.');
    }
    await _client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
    );
    return true;
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) =>
      _client.auth.signInWithPassword(email: email.trim(), password: password);

  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final res = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': displayName.trim()},
    );
    return res.session == null
        ? SignUpResult.needsEmailConfirmation
        : SignUpResult.signedIn;
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
    // Also forget the Google account so the picker shows next time.
    if (_googleInit != null) unawaited(_google.signOut());
  }
}

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) =>
    AuthRepository(ref.watch(supabaseClientProvider));
