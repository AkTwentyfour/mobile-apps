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
    defaultValue: 'https://daszifkeupkrlxguroog.supabase.co',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRhc3ppZmtldXBrcmx4Z3Vyb29nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY2MjQ4NTUsImV4cCI6MjExMjIwMDg1NX0.mI2-1_bcwkX0vzl5FnRXSnNYcxl_O2Qacw08BPvDi4w',
  );

  /// Login memakai nomor HP + PIN. Di Supabase disimpan sebagai email
  /// "<nomorhp>@ecobank.app" dengan password = PIN (6 digit).
  static const domainEmail = 'ecobank.app';

  static bool get siap =>
      !supabaseUrl.contains('ISI-PROJECT-ID') &&
      !supabaseAnonKey.startsWith('ISI_');
}
