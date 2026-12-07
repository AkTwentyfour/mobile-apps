import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';

/// Admin mengatur nilai jual per kg. Poin/kg dihitung otomatis (1 poin = Rp100).
class AdminHargaPage extends StatefulWidget {
  const AdminHargaPage({super.key});

  @override
  State<AdminHargaPage> createState() => _AdminHargaPageState();
}

class _AdminHargaPageState extends State<AdminHargaPage> {
  final Map<String, int> _draft = {};
  bool _memuat = false;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    for (final k in s.kategori) {
      _draft.putIfAbsent(k.id, () => k.hargaPerKg);
    }
    final berubah = s.kategori.any((k) => _draft[k.id] != k.hargaPerKg);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Kategori & Harga'),
            SizedBox(height: 2),
            Text('Nilai jual per kg dari pengepul', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.teksAbu)),
          ],
        ),
        shape: const Border(bottom: BorderSide(color: AppColors.garis)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        children: [
          const KotakInfo('Poin dihitung otomatis: 1 poin = Rp100 nilai jual. Perubahan berlaku untuk penimbangan berikutnya.'),
          const SizedBox(height: 12),
          for (final k in s.kategori)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Kartu(
                radius: 16,
                padding: const EdgeInsets.all(14),
                borderColor: k.residu
                    ? const Color(0xFFB8C2BA)
                    : (_draft[k.id] != k.hargaPerKg ? const Color(0xFFE8B44C) : AppColors.garis),
                borderWidth: _draft[k.id] != k.hargaPerKg ? 1.5 : 1,
                child: Column(
                  children: [
                    Row(
                      children: [
                        KategoriIkon(k),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(k.nama, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                              Text(
                                k.residu
                                    ? 'Tidak dapat didaur ulang · tetap dijemput'
                                    : (_draft[k.id] != k.hargaPerKg ? 'Diubah dari ${rupiah(k.hargaPerKg)} · belum disimpan' : k.contoh),
                                style: const TextStyle(fontSize: 11, color: AppColors.teksAbu),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          k.residu ? '0 poin · tetap' : '${_draft[k.id]! ~/ 100} poin/kg',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: k.residu ? const Color(0xFF4B5563) : AppColors.hijauTeks),
                        ),
                      ],
                    ),
                    if (!k.residu) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _btn(Icons.remove, _draft[k.id]! > 0 ? () => setState(() => _draft[k.id] = _draft[k.id]! - 100) : null, false),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: AppColors.latar, borderRadius: BorderRadius.circular(12)),
                              child: Text('${rupiah(_draft[k.id]!)} /kg', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          _btn(Icons.add, () => setState(() => _draft[k.id] = _draft[k.id]! + 100), true),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.garis))),
        child: SafeArea(
          top: false,
          child: TombolUtama(
            label: berubah ? 'Simpan perubahan harga' : 'Harga sudah tersimpan',
            memuat: _memuat,
            onPressed: berubah
                ? () async {
                    setState(() => _memuat = true);
                    await jalankan(
                      context,
                      () => s.simpanHarga(Map.of(_draft)),
                      sukses: 'Harga baru berlaku untuk penimbangan berikutnya',
                    );
                    if (mounted) setState(() => _memuat = false);
                  }
                : null,
          ),
        ),
      ),
    );
  }

  Widget _btn(IconData icon, VoidCallback? onTap, bool utama) {
    return Material(
      color: utama ? AppColors.hijau : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: utama ? BorderSide.none : const BorderSide(color: AppColors.garisInput),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(width: 44, height: 44, child: Icon(icon, size: 18, color: utama ? Colors.white : AppColors.teks)),
      ),
    );
  }
}
