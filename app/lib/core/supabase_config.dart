/// Where the app finds its Supabase project.
///
/// Only the publishable key belongs here: it is built for client apps and is
/// limited by row-level security. The secret key must never be in the app.
/// Override either value with `--dart-define` to point at another project.
abstract final class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://elifdwiwmnqxfoqotxvf.supabase.co',
  );

  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_IkpcUQH0jYsunUEOnh7UVQ_4X6z8C0P',
  );

  /// `--dart-define=RENTSTACK_DEMO=true` keeps the in-memory demo even when
  /// Supabase is reachable (screenshots, demos without a network).
  static const demo = bool.fromEnvironment('RENTSTACK_DEMO');

  /// Web OAuth Client ID from Google Cloud Console (required on Android
  /// Credential Manager as `serverClientId`).
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue:
        '570841009938-56f0g6esmb4vdnr5lg815v8mij27api6.apps.googleusercontent.com',
  );

  /// Optional iOS OAuth Client ID (when not set via GIDClientID in Info.plist).
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );
}
