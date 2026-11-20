import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// An error that is safe to show to the user as-is.
class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;

  /// Machine-readable code (e.g. `invalid_invite`, `slot_full`).
  final String? code;

  @override
  String toString() => message;
}

/// Turns any thrown object into a short, human, non-technical sentence.
///
/// Server-side SQL functions raise exceptions whose `message` is a stable code
/// (e.g. `invalid_invite`). Those are mapped here so copy stays consistent.
String friendlyError(Object error) {
  if (error is AppException) return error.message;
  if (error is SocketException || error is TimeoutException) {
    return "You're offline or the connection is slow. Check your internet and try again.";
  }
  if (error is AuthException) return _authMessage(error);
  if (error is PostgrestException) {
    return _serverCodeMessages[error.message] ??
        'Something went wrong on our side. Please try again.';
  }
  return 'Something went wrong. Please try again.';
}

String _authMessage(AuthException e) {
  final code = e.code ?? '';
  return switch (code) {
    'invalid_credentials' => 'That email and password don’t match.',
    'email_not_confirmed' =>
      'Please confirm your email first. Check your inbox for the link.',
    'user_already_exists' || 'email_exists' =>
      'An account with this email already exists. Try signing in.',
    'weak_password' => 'Choose a stronger password (at least 8 characters).',
    'over_request_rate_limit' || 'over_email_send_rate_limit' =>
      'Too many attempts. Please wait a minute and try again.',
    _ => e.message.isNotEmpty ? e.message : 'Sign-in failed. Please try again.',
  };
}

/// Codes raised by our SQL functions (`raise exception '<code>'`).
const _serverCodeMessages = <String, String>{
  'invalid_invite':
      'That code isn’t valid. Ask your stall manager for a new one.',
  'already_staff': 'You’re already registered as stall staff.',
  'not_authenticated': 'Your session expired. Please sign in again.',
};
