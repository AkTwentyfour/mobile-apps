import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../login_page.dart';

class SuperAdminUsersPage extends StatefulWidget {
  const SuperAdminUsersPage({super.key});

  @override
  State<SuperAdminUsersPage> createState() => _SuperAdminUsersPageState();
}

class _SuperAdminUsersPageState extends State<SuperAdminUsersPage> {
  List<Profil> _semua = [];
  bool _memuat = true;
  int _filter = 0; // 0=Semua, 1=Nasabah, 2=Petugas, 3=Admin, 4=Super Admin
  final _cari = TextEditingController();

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() => _memuat = true);
    try {
      final list = await AppScope.read(context).muatSemuaUser();
      if (!mounted) return;
      setState(() {
        _semua = list;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _memuat = false);
      toast(context, '$e', galat: true);
    }
  }

  String _labelPeran(Peran p) {
    switch (p) {
      case Peran.nasabah:
        return 'Nasabah';
      case Peran.petugas:
        return 'Petugas';
      case Peran.admin:
        return 'Admin';
      case Peran.superAdmin:
        return 'Super Admin';
    }
  }

  Color _bgPeran(Peran p) {
    switch (p) {
      case Peran.nasabah:
        return AppColors.hijauMuda;
      case Peran.petugas:
        return AppColors.biruBg;
      case Peran.admin:
        return AppColors.kuningBg;
      case Peran.superAdmin:
        return AppColors.merahBg;
    }
  }

  Color _fgPeran(Peran p) {
    switch (p) {
      case Peran.nasabah:
        return AppColors.hijauStatus;
      case Peran.petugas:
        return AppColors.biru;
      case Peran.admin:
        return AppColors.kuning;
      case Peran.superAdmin:
        return AppColors.merah;
    }
  }

  List<Profil> get _hasil {
    final q = _cari.text.trim().toLowerCase();
    return _semua.where((u) {
      final cocokPeran = _filter == 0 || u.peran == Peran.values[_filter - 1];
      final cocokCari = q.isEmpty ||
          u.nama.toLowerCase().contains(q) ||
          u.noHp.toLowerCase().contains(q);
      return cocokPeran && cocokCari;
    }).toList();
  }

  Future<void> _keluar() async {
    await AppScope.read(context).keluar();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  void _editUser(Profil u) {
    Peran peranPilih = u.peran;
    final wilayahCtrl = TextEditingController(text: u.wilayah);
    final rwCtrl = TextEditingController(text: u.rwLayanan.join(','));
    bool simpan = false;

    bukaLembar(
      context,
      judul: 'Kelola Akun: ${u.nama}',
      isi: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            BarisInfo('No. HP', u.noHp),
            BarisInfo('Saldo Poin', '${angka(u.saldo)} poin'),
            const SizedBox(height: 12),
            const Text('Peran Akun', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: Peran.values.map((p) {
                final aktif = peranPilih == p;
                return ChoiceChip(
                  label: Text(_labelPeran(p)),
                  selected: aktif,
                  onSelected: (_) => setModal(() => peranPilih = p),
                );
              }).toList(),
            ),
            if (peranPilih == Peran.petugas) ...[
              const SizedBox(height: 14),
              const Text('Wilayah Petugas', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              TextField(
                controller: wilayahCtrl,
                decoration: const InputDecoration(hintText: 'Contoh: RW 01–06'),
              ),
              const SizedBox(height: 10),
              const Text('RW Layanan (pisahkan koma)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              TextField(
                controller: rwCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'Contoh: 1,2,3,4,5,6'),
              ),
            ],
            const SizedBox(height: 20),
            TombolUtama(
              label: 'Simpan Perubahan',
              icon: Icons.save_outlined,
              memuat: simpan,
              onPressed: () async {
                final rwList = rwCtrl.text
                    .split(',')
                    .map((e) => int.tryParse(e.trim()))
                    .whereType<int>()
                    .toList();
                setModal(() => simpan = true);
                final ok = await jalankan<bool>(
                  context,
                  () async {
                    await AppScope.read(context).ubahPeranUser(
                      userId: u.id,
                      peranBaru: peranPilih,
                      wilayah: wilayahCtrl.text.trim(),
                      rwLayanan: rwList,
                    );
                    return true;
                  },
                  sukses: 'Peran ${u.nama} diperbarui menjadi ${_labelPeran(peranPilih)}',
                );
                if (!ctx.mounted) return;
                setModal(() => simpan = false);
                if (ok == true) {
                  Navigator.pop(ctx);
                  _muat();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final daftar = _hasil;

    return Column(
      children: [
        HeaderHijau(
          inisial: inisialDari(s.namaAdmin),
          judul: 'Super Admin',
          sub: 'Kelola ${_semua.length} pengguna EcoBank',
          trailing: IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: _keluar,
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _muat,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextField(
                  controller: _cari,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Cari nama atau nomor HP…',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(5, (i) {
                      const label = ['Semua', 'Nasabah', 'Petugas', 'Admin', 'Super Admin'];
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(label[i]),
                          selected: _filter == i,
                          onSelected: (_) => setState(() => _filter = i),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 14),
                if (_memuat)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (daftar.isEmpty)
                  const KotakInfo('Tidak ada pengguna yang cocok dengan filter.')
                else
                  ...daftar.map(
                    (u) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Kartu(
                        onTap: () => _editUser(u),
                        child: Row(
                          children: [
                            Avatar(inisialDari(u.nama), bg: _fgPeran(u.peran), size: 42),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(u.nama, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text(
                                    u.peran == Peran.petugas && u.wilayah.isNotEmpty
                                        ? '${u.noHp} · ${u.wilayah}'
                                        : '${u.noHp} · ${angka(u.saldo)} poin',
                                    style: const TextStyle(fontSize: 12, color: AppColors.teksAbu),
                                  ),
                                ],
                              ),
                            ),
                            Pill(_labelPeran(u.peran), bg: _bgPeran(u.peran), fg: _fgPeran(u.peran)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}