import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme.dart';
import 'login_page.dart';
import 'nasabah/nasabah_shell.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  bool _animasiSelesai = false;
  bool? _adaSesi;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final s = AppScope.read(context);
      final ok = await s.pulihkanSesi();
      if (!ok) {
        try {
          await s.muatKategoriPublik();
        } catch (_) {
          // Tetap lanjut ke Beranda walau gagal memuat kategori awal
        }
      }
      if (!mounted) return;
      _adaSesi = ok;
      _lanjut();
    });
  }

  void _lanjut() {
    if (!_animasiSelesai || _adaSesi == null || !mounted) return;
    final s = AppScope.read(context);
    final Widget tujuan = _adaSesi! && s.peran != null
        ? halamanAwal(s.peran!)
        : const NasabahShell(); // Mode tamu: langsung ke Beranda
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => tujuan));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.hijauTua,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
                child: const Icon(Icons.recycling, size: 52, color: AppColors.hijauTeks),
              ),
              const SizedBox(height: 24),
              const Text('EcoBank', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('Ubah Sampah Jadi Poin & Berkah', style: TextStyle(color: AppColors.hijauPucat, fontSize: 14)),
              const SizedBox(height: 40),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1500),
                onEnd: () {
                  _animasiSelesai = true;
                  _lanjut();
                },
                builder: (context, v, _) => Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: v,
                        minHeight: 8,
                        backgroundColor: AppColors.hijauGelap,
                        color: const Color(0xFFF3E3A3),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            v < 0.5 ? 'Menyambungkan ke server…' : 'Memuat kategori sampah…',
                            style: const TextStyle(color: AppColors.hijauPucat, fontSize: 12),
                          ),
                        ),
                        Text(
                          '${(v * 100).round()}%',
                          style: const TextStyle(color: Color(0xFFF3E3A3), fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}