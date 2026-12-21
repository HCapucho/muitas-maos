/// Values passed at build time with `--dart-define-from-file=env.json`.
/// See `env.example.json`.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Fails fast with a clear message when the app was built without env.json.
  static void ensureLoaded() {
    if (supabaseUrl.isEmpty || supabasePublishableKey.isEmpty) {
      throw StateError(
        'Missing SUPABASE_URL or SUPABASE_PUBLISHABLE_KEY. '
        'Run with --dart-define-from-file=env.json (see env.example.json).',
      );
    }
  }
}
