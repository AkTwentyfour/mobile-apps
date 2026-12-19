/// Konfigurasi Supabase.
///
/// Cara 1 (paling mudah): ganti dua nilai defaultValue di bawah dengan
/// Project URL & anon public key dari Supabase Dashboard > Project Settings > API.
///
/// Cara 2: biarkan file ini, lalu jalankan:
///   flutter run -d chrome --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...
class Konfig {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://jhgplpcakicjpqiuvifl.supabase.co/rest/v1/',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImpoZ3BscGNha2ljanBxaXV2aWZsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc2Njk5NDMsImV4cCI6MjExMzI0NTk0M30.5twYdVpdPgo6GTzoNS7VczKpyrXD_SyCb3IAHM0ZhSs',
  );

  /// Login memakai nomor HP + PIN. Di Supabase disimpan sebagai email
  /// "<nomorhp>@ecobank.app" dengan password = PIN (6 digit).
  static const domainEmail = 'ecobank.app';

  static bool get siap =>
      !supabaseUrl.contains('ISI-PROJECT-ID') &&
      !supabaseAnonKey.startsWith('ISI_');
}
