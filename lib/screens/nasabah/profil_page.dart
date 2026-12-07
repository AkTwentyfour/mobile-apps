import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/peta.dart';
import '../login_page.dart';

class ProfilNasabahPage extends StatelessWidget {
  const ProfilNasabahPage({super.key});

  static const _tips = {
    'plastik': 'Bilas, keringkan, lepas label bila bisa.',
    'kertas': 'Lipat kardus, ikat koran/HVS. Jangan basah atau berminyak.',
    'logam': 'Pipihkan kaleng, pisahkan dari plastik.',
    'kaca': 'Botol & toples utuh. Pecahan dibungkus kardus dan diberi tanda.',
    'dapur': 'Kantong terpisah dan tertutup. Tidak mendapat poin.',
  };

  Future<void> _keluar(BuildContext context) async {
    final ya = await konfirmasiKeluar(context, 'Poin dan riwayat setoranmu tetap aman. Masuk lagi kapan saja dengan nomor HP dan PIN.');
    if (!ya || !context.mounted) return;
    await jalankan(context, () => AppScope.read(context).keluar());
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginPage()), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil'), shape: const Border(bottom: BorderSide(color: AppColors.garis))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: AppColors.hijauTua, borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                Avatar(inisialDari(s.namaNasabah), bg: Colors.white, fg: AppColors.hijauTua, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.namaNasabah, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text('Nasabah · RW ${s.rwNasabah.toString().padLeft(2, '0')} · ${s.saldoSaya} poin', style: const TextStyle(color: AppColors.hijauPucat, fontSize: 12)),
                      Text(s.teleponNasabah, style: const TextStyle(color: AppColors.hijauPucat, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Kartu(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                MenuBaris(
                  icon: Icons.location_on_outlined,
                  judul: 'Alamat titik jemput',
                  sub: s.alamatNasabah,
                  onTap: () => bukaLembar(
                    context,
                    judul: 'Alamat titik jemput',
                    isi: (ctx) => const _FormAlamat(),
                  ),
                ),
                MenuBaris(
                  icon: Icons.lock_outline,
                  judul: 'Ubah PIN',
                  sub: 'Keamanan akun',
                  onTap: () => bukaLembar(context, judul: 'Ubah PIN', isi: formUbahPin),
                ),
                MenuBaris(
                  icon: Icons.help_outline,
                  judul: 'Panduan memilah sampah',
                  sub: 'Kategori, contoh & poin per kg',
                  garisBawah: false,
                  onTap: () => bukaLembar(
                    context,
                    judul: 'Panduan memilah sampah',
                    isi: (ctx) => Column(
                      children: [
                        for (final k in s.kategori)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: AppColors.latar, borderRadius: BorderRadius.circular(12)),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                KategoriIkon(k, size: 34),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('${k.nama} · ${k.residu ? '0 poin' : '${k.poinPerKg} poin/kg'}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 2),
                                      Text('${k.contoh}. ${_tips[k.id] ?? ''}', style: const TextStyle(fontSize: 12, height: 1.4, color: AppColors.teksAbu)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TombolKedua(label: 'Keluar', icon: Icons.logout, warna: AppColors.merah, onPressed: () => _keluar(context)),
          const SizedBox(height: 10),
          const Text('EcoBank v1.0 (MVP)', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppColors.teksPudar)),
        ],
      ),
    );
  }
}

/// Ubah alamat & titik GPS rumah (dipakai otomatis di Form Setoran).
class _FormAlamat extends StatefulWidget {
  const _FormAlamat();

  @override
  State<_FormAlamat> createState() => _FormAlamatState();
}

class _FormAlamatState extends State<_FormAlamat> {
  final _alamat = TextEditingController();
  LatLng? _titik;
  int _rw = 1;
  bool _memuat = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_alamat.text.isEmpty) {
      final s = AppScope.read(context);
      _alamat.text = s.saya?.alamat ?? '';
      _rw = (s.rwNasabah >= 1 && s.rwNasabah <= 12) ? s.rwNasabah : 1;
      _titik = s.titikRumah;
    }
  }

  @override
  void dispose() {
    _alamat.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final titik = _titik;
    if (titik == null) {
      toast(context, 'Tentukan titik di peta dulu', galat: true);
      return;
    }
    setState(() => _memuat = true);
    final ok = await jalankan(context, () async {
      await AppScope.read(context).ubahLokasi(alamat: _alamat.text.trim(), rw: _rw, titik: titik);
      return true;
    });
    if (!mounted) return;
    setState(() => _memuat = false);
    if (ok == true) {
      toast(context, 'Alamat titik jemput disimpan');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.read(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PilihLokasi(
          awal: s.titikRumah,
          tinggi: 220,
          onBerubah: (titik, alamat) {
            _titik = titik;
            if (alamat != null && _alamat.text.trim().isEmpty) _alamat.text = alamat;
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _alamat,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Alamat lengkap / patokan'),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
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
        const SizedBox(height: 16),
        TombolUtama(label: 'Simpan alamat', icon: Icons.save_outlined, memuat: _memuat, onPressed: _simpan),
      ],
    );
  }
}
