/// Build-time configuration, injected with `--dart-define-from-file=env.json`.
///
/// Nothing in here is a server secret: the Supabase publishable (or legacy anon) key is
/// designed to ship in clients and is protected by Row Level Security. Real
/// secrets (service-role key, FCM service account) live only in Supabase
/// Edge Function secrets.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// OAuth "Web application" client ID. Used as `serverClientId` so Google
  /// issues an ID token that Supabase can verify.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// OAuth "iOS" client ID. Only used on iOS.
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  static bool get hasGoogleSignIn => googleWebClientId.isNotEmpty;
}
