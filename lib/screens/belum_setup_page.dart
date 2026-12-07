import 'package:flutter/material.dart';

import '../theme.dart';

/// Muncul bila URL & anon key Supabase belum diisi di lib/config.dart.
class BelumSetupPage extends StatelessWidget {
  const BelumSetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    const langkah = [
      'Buat project di supabase.com (gratis).',
      'Buka SQL Editor, tempel isi supabase/schema.sql, lalu Run.',
      'Authentication > Sign In / Providers > Email: matikan "Confirm email".',
      'Project Settings > API: salin Project URL & anon public key.',
      'Tempel keduanya ke lib/config.dart, lalu jalankan ulang aplikasi.',
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.storage_rounded, size: 56, color: AppColors.hijauTua),
            const SizedBox(height: 16),
            const Text('Database belum tersambung', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Isi konfigurasi Supabase dulu agar EcoBank bisa menyimpan data.', style: TextStyle(color: AppColors.teksAbu, height: 1.5)),
            const SizedBox(height: 20),
            for (var i = 0; i < langkah.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: AppColors.hijauTua,
                      child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(langkah[i], style: const TextStyle(height: 1.5))),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            const Text('Panduan lengkap ada di README.md.', style: TextStyle(color: AppColors.teksAbu)),
          ],
        ),
      ),
    );
  }
}
