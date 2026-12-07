import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../data/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/peta.dart';
import 'nasabah/nasabah_shell.dart';

/// Pendaftaran nasabah baru + titik rumah dari GPS.
class DaftarPage extends StatefulWidget {
  const DaftarPage({super.key});

  @override
  State<DaftarPage> createState() => _DaftarPageState();
}

class _DaftarPageState extends State<DaftarPage> {
  final _nama = TextEditingController();
  final _hp = TextEditingController();
  final _pin = TextEditingController();
  final _ulang = TextEditingController();
  final _alamat = TextEditingController();
  int _rw = 4;
  LatLng? _titik;
  bool _alamatDiketik = false;
  bool _memuat = false;

  @override
  void dispose() {
    for (final c in [_nama, _hp, _pin, _ulang, _alamat]) {
      c.dispose();
    }
    super.dispose();
  }

  void _lokasiBerubah(LatLng titik, String? alamat) {
    _titik = titik;
    if (alamat != null && !_alamatDiketik) {
      _alamat.text = alamat;
    }
  }

  Future<void> _daftar() async {
    final hp = _hp.text.replaceAll(RegExp(r'[^0-9]'), '');
    String? salah;
    if (_nama.text.trim().length < 3) {
      salah = 'Isi nama lengkap';
    } else if (hp.length < 10) {
      salah = 'Nomor HP minimal 10 digit';
    } else if (_pin.text.length != 6 || int.tryParse(_pin.text) == null) {
      salah = 'PIN harus 6 digit angka';
    } else if (_pin.text != _ulang.text) {
      salah = 'Ulangi PIN belum sama';
    } else if (_alamat.text.trim().isEmpty) {
      salah = 'Isi alamat titik jemput';
    }
    if (salah != null) {
      toast(context, salah, galat: true);
      return;
    }
    setState(() => _memuat = true);
    final s = AppScope.read(context);
    final ok = await jalankan(context, () async {
      await s.daftar(
        nama: _nama.text.trim(),
        hp: hp,
        pin: _pin.text,
        alamat: _alamat.text.trim(),
        rw: _rw,
        titik: _titik,
      );
      return true;
    });
    if (!mounted) return;
    setState(() => _memuat = false);
    if (ok == true) {
      toast(context, 'Akun berhasil dibuat. Selamat datang!');
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const NasabahShell()), (r) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration dek(String label, {String? hint}) => InputDecoration(labelText: label, hintText: hint, counterText: '');
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Nasabah'), shape: const Border(bottom: BorderSide(color: AppColors.garis))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          TextField(controller: _nama, textCapitalization: TextCapitalization.words, decoration: dek('Nama lengkap')),
          const SizedBox(height: 12),
          TextField(controller: _hp, keyboardType: TextInputType.phone, decoration: dek('Nomor HP (WhatsApp)', hint: '08xxxxxxxxxx')),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: TextField(controller: _pin, obscureText: true, maxLength: 6, keyboardType: TextInputType.number, decoration: dek('PIN 6 digit'))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: _ulang, obscureText: true, maxLength: 6, keyboardType: TextInputType.number, decoration: dek('Ulangi PIN'))),
            ],
          ),
          const SizedBox(height: 18),
          const Text('Titik jemput (rumah)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Izinkan akses lokasi di browser agar pin otomatis di rumahmu.', style: TextStyle(fontSize: 11, color: AppColors.teksAbu)),
          const SizedBox(height: 10),
          PilihLokasi(onBerubah: _lokasiBerubah, gpsOtomatis: true),
          const SizedBox(height: 12),
          TextField(
            controller: _alamat,
            maxLines: 2,
            onChanged: (_) => _alamatDiketik = true,
            decoration: dek('Alamat lengkap (jalan, no. rumah, RT)'),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.garisInput),
            ),
            child: Row(
              children: [
                const Expanded(child: Text('RW', style: TextStyle(fontSize: 13, color: AppColors.teksAbu))),
                DropdownButton<int>(
                  value: _rw,
                  underline: const SizedBox.shrink(),
                  items: [for (var i = 1; i <= 12; i++) DropdownMenuItem(value: i, child: Text('RW ${i.toString().padLeft(2, '0')}'))],
                  onChanged: (v) => setState(() => _rw = v ?? _rw),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TombolUtama(label: 'Daftar & Masuk', icon: Icons.check, memuat: _memuat, onPressed: _daftar),
          const SizedBox(height: 10),
          const KotakInfo('Akun baru otomatis berperan sebagai Nasabah. Akun Petugas/Admin diatur oleh pengelola di database.'),
        ],
      ),
    );
  }
}
