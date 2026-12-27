import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'admin/admin_shell.dart';
import 'daftar_page.dart';
import 'nasabah/nasabah_shell.dart';
import 'petugas/petugas_shell.dart';
import 'super_admin/super_admin_shell.dart';

/// Halaman pertama sesuai peran akun.
Widget halamanAwal(Peran p) {
  switch (p) {
    case Peran.nasabah:
      return const NasabahShell();
    case Peran.petugas:
      return const PetugasShell();
    case Peran.admin:
      return const AdminShell();
    case Peran.superAdmin:
      return const SuperAdminShell();
  }
}

const _labelPeran = ['Nasabah', 'Petugas', 'Admin', 'Super Admin'];

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  Peran _peran = Peran.nasabah;
  final _hp = TextEditingController();
  final _pin = TextEditingController();
  bool _memuat = false;

  @override
  void dispose() {
    _hp.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    final hp = _hp.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (hp.length < 10 || _pin.text.length != 6) {
      toast(context, 'Isi nomor HP dan PIN 6 digit', galat: true);
      return;
    }
    setState(() => _memuat = true);
    final s = AppScope.read(context);
    final ok = await jalankan(context, () async {
      await s.masuk(hp, _pin.text);
      return true;
    });
    if (!mounted) return;
    setState(() => _memuat = false);
    if (ok != true || s.peran == null) return;
    if (s.peran != _peran) {
      toast(context, 'Akun ini terdaftar sebagai ${_labelPeran[s.peran!.index]}');
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => halamanAwal(s.peran!)),
      (_) => false,
    );
  }

  String get _catatan {
    switch (_peran) {
      case Peran.nasabah:
        return 'Belum punya akun? Daftar sebagai nasabah dengan tombol di atas.';
      case Peran.petugas:
        return 'Akun petugas dibuat admin: daftar dulu, lalu admin mengubah perannya di database (supabase/seed_demo.sql).';
      case Peran.admin:
        return 'Akun admin untuk pengelola: bagi tugas petugas, setujui pencairan, atur harga.';
      case Peran.superAdmin:
        return 'Akun super admin untuk pengelola utama: memantau seluruh data operasional dan peran pengguna.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(24, 56, 24, 28),
            decoration: const BoxDecoration(
              color: AppColors.hijauTua,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Masuk ke EcoBank', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('Pilih peran akun Anda', style: TextStyle(color: AppColors.hijauPucat, fontSize: 13)),
                const SizedBox(height: 20),
                TabSegmen(
                  label: _labelPeran,
                  aktif: _peran.index,
                  onPilih: (i) => setState(() => _peran = Peran.values[i]),
                  gelap: true,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Nomor Handphone', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                TextField(
                  controller: _hp,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(hintText: '08xxxxxxxxxx'),
                ),
                const SizedBox(height: 18),
                const Text('PIN (6 digit)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                TextField(
                  controller: _pin,
                  obscureText: true,
                  maxLength: 6,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(counterText: '', hintText: '••••••'),
                  onSubmitted: (_) => _masuk(),
                ),
                const SizedBox(height: 24),
                TombolUtama(
                  label: 'Masuk sebagai ${_labelPeran[_peran.index]}',
                  icon: Icons.arrow_forward,
                  memuat: _memuat,
                  onPressed: _masuk,
                ),
                const SizedBox(height: 10),
                if (_peran == Peran.nasabah)
                  TombolKedua(
                    label: 'Daftar akun nasabah baru',
                    icon: Icons.person_add_alt,
                    warna: AppColors.hijau,
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DaftarPage())),
                  ),
                TextButton(
                  onPressed: () => toast(context, 'Hubungi admin bank sampah unitmu untuk reset PIN.'),
                  child: const Text('Lupa PIN?', style: TextStyle(color: AppColors.hijauTeks, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 16),
                KotakInfo(_catatan, bg: AppColors.latar, fg: const Color(0xFF3C4B40)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}