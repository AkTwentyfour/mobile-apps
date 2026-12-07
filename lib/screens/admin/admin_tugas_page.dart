import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';

/// Admin membagi setoran berstatus Diajukan ke petugas.
class AdminTugasPage extends StatefulWidget {
  const AdminTugasPage({super.key});

  @override
  State<AdminTugasPage> createState() => _AdminTugasPageState();
}

class _AdminTugasPageState extends State<AdminTugasPage> {
  int _tab = 0;

  Future<void> _pilihPetugas(Setoran x) async {
    final s = AppScope.read(context);
    if (s.petugas.isEmpty) {
      toast(context, 'Belum ada akun petugas', galat: true);
      return;
    }
    var pilih = x.petugasId ?? s.saranPetugas(x)!.id;
    final hasil = await bukaLembar<String>(
      context,
      judul: 'Pilih petugas',
      isi: (ctx) => StatefulBuilder(
        builder: (ctx, setLembar) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${x.id} · ${x.nasabah} · ${x.alamat}', style: const TextStyle(fontSize: 12, color: AppColors.teksAbu)),
            const SizedBox(height: 12),
            for (final p in s.petugas)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Kartu(
                  onTap: () => setLembar(() => pilih = p.id),
                  radius: 14,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  color: pilih == p.id ? AppColors.hijauMuda : Colors.white,
                  borderColor: pilih == p.id ? AppColors.hijau : AppColors.garisInput,
                  borderWidth: pilih == p.id ? 1.5 : 1,
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: pilih == p.id ? AppColors.hijau : const Color(0xFFB8C7BB), width: pilih == p.id ? 6 : 1.5),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.nama, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                            Text(
                              '${p.wilayah} · ${s.bebanPetugas(p.id) == 0 ? 'belum ada tugas' : '${s.bebanPetugas(p.id)} tugas aktif'}',
                              style: const TextStyle(fontSize: 11, color: AppColors.teksAbu),
                            ),
                          ],
                        ),
                      ),
                      if (p.melayani(x.rw) && p.rw.length < 6)
                        const Pill('Sesuai wilayah', bg: AppColors.hijauBg, fg: AppColors.hijauStatus),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 6),
            TombolUtama(
              label: 'Tugaskan ke ${s.petugasById(pilih)!.nama}',
              onPressed: () => Navigator.pop(ctx, pilih),
            ),
            const SizedBox(height: 10),
            TombolKedua(label: 'Batal', onPressed: () => Navigator.pop(ctx)),
          ],
        ),
      ),
    );
    if (hasil == null || !mounted) return;
    await jalankan(
      context,
      () => s.tugaskan(x.id, hasil),
      sukses: 'Tugas ${x.id} dikirim ke ${s.petugasById(hasil)?.nama ?? 'petugas'}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final belum = s.belumDitugaskan;
    final sudah = s.sudahDitugaskan;
    final list = _tab == 0 ? belum : sudah;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Bagi Tugas Penjemputan'),
            SizedBox(height: 2),
            Text('Tugaskan setoran ke petugas sesuai wilayah', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.teksAbu)),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Column(
              children: [
                TabSegmen(
                  label: ['Belum ditugaskan (${belum.length})', 'Sudah ditugaskan (${sudah.length})'],
                  aktif: _tab,
                  onPilih: (i) => setState(() => _tab = i),
                ),
                if (_tab == 0 && belum.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final n = await jalankan(context, s.bagiOtomatis);
                        if (n != null && context.mounted) {
                          toast(context, '$n setoran dibagi otomatis ke petugas sesuai wilayah');
                        }
                      },
                      icon: const Icon(Icons.bolt, size: 18),
                      label: const Text('Bagi otomatis sesuai wilayah'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.hijauTua,
                        backgroundColor: const Color(0xFFF3F8F3),
                        side: const BorderSide(color: AppColors.hijau),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        _tab == 0 ? 'Semua setoran sudah ditugaskan.' : 'Belum ada tugas yang dibagikan.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.teksAbu),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => _kartu(s, list[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _kartu(AppState s, Setoran x) {
    final p = s.petugasById(x.petugasId);
    return Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(x.nasabah, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    Text('${x.id} · ${x.alamat}', style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              p != null && x.status == StatusSetoran.diajukan
                  ? const Pill('Ditugaskan', bg: AppColors.hijauMuda, fg: AppColors.hijauTua)
                  : StatusChip(x.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            x.items.map((i) => '${s.kat(i.kategoriId).namaPendek} ${i.kemasanLabel}').join(' + '),
            style: const TextStyle(fontSize: 12, color: Color(0xFF3C4B40)),
          ),
          const SizedBox(height: 2),
          Text('Jadwal: ${tglPendek(x.tanggal)} · ${x.slot}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          if (p == null)
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: const TextStyle(fontSize: 11, color: AppColors.teksAbu),
                      children: [
                        const TextSpan(text: 'Saran: '),
                        TextSpan(text: s.saranPetugas(x)?.nama ?? '-', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.teks)),
                      ],
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: () => _pilihPetugas(x),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.hijau,
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Tugaskan'),
                ),
              ],
            )
          else
            Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
              decoration: BoxDecoration(color: AppColors.latar, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Avatar(p.inisial, bg: AppColors.hijauMuda, fg: AppColors.hijauTua, size: 30),
                  const SizedBox(width: 10),
                  Expanded(child: Text(p.nama, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                  if (x.status == StatusSetoran.diajukan)
                    OutlinedButton(
                      onPressed: () => _pilihPetugas(x),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.teks,
                        side: const BorderSide(color: AppColors.garisInput),
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Ganti'),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Text('sedang menjemput', style: TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
