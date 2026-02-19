class SupabaseConfig {
  static const String supabaseUrl = 'https://fsdmlspamdxyracfcmvp.supabase.co';

  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZzZG1sc3BhbWR4eXJhY2ZjbXZwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTgyMzYwMzgsImV4cCI6MjA3MzgxMjAzOH0.O47CWpxcs3FLY6oDlK43Wr6NxGpgOgmotTZpHgAoGEc';
  static bool get isConfigured {
    return supabaseUrl != 'SUPABASE_URL_AQUI' &&
        supabaseAnonKey != 'SUPABASE_ANON_KEY_AQUI' &&
        supabaseUrl.isNotEmpty &&
        supabaseAnonKey.isNotEmpty;
  }
}
