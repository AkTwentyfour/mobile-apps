// =====================================================================
// EcoBank – Aplikasi Bank Sampah (Nasabah, Petugas, Admin)
// Mobile Apps · Sistem Informasi, FKI, Universitas Muhammadiyah Surakarta
//
// Database : Supabase (PostgreSQL) -> lihat supabase/schema.sql & README.md
// GPS/Peta : geolocator + flutter_map (OpenStreetMap)
// Jalankan : flutter run -d chrome
// =====================================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'data/app_state.dart';
import 'screens/belum_setup_page.dart';
import 'screens/splash_page.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Konfig.siap) {
    await Supabase.initialize(url: Konfig.supabaseUrl, anonKey: Konfig.supabaseAnonKey);
  }
  runApp(EcoBankApp(state: AppState()));
}

class EcoBankApp extends StatelessWidget {
  const EcoBankApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'EcoBank',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        // Di Chrome, tampilan dibatasi selebar ponsel agar mirip aplikasi mobile.
        builder: (context, child) => ColoredBox(
          color: const Color(0xFFDDE5DE),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: ClipRect(child: child ?? const SizedBox.shrink()),
            ),
          ),
        ),
        home: Konfig.siap ? const SplashPage() : const BelumSetupPage(),
      ),
    );
  }
}
