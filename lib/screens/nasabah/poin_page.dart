import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import 'voucher_page.dart';

/// Program poin: tukar voucher Kopdes atau tarik tunai (diserahkan manual).
class PoinPage extends StatefulWidget {
  const PoinPage({super.key});

  @override
  State<PoinPage> createState() => _PoinPageState();
}

class _PoinPageState extends State<PoinPage> {
  int _tab = 0;
  bool _memuat = false;
  int? _jumlah; // poin yang dicairkan
  MetodeTerima _metode = MetodeTerima.kantor;

  static const _nominalVoucher = [10000, 25000, 50000];

  Future<void> _tukar(int nominal) async {
    final s = AppScope.read(context);
    final poin = nominal ~/ 100;
    final ok = await bukaLembar<bool>(
      context,
      judul: 'Tukar $poin poin?',
      isi: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Kamu akan mendapat voucher belanja ${rupiah(nominal)} untuk Kopdes Merah Putih. Sisa poin: ${angka(s.poinTersedia - poin)}.',
            style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.teksAbu),
          ),
          const SizedBox(height: 16),
          TombolUtama(label: 'Tukar Sekarang', onPressed: () => Navigator.pop(ctx, true)),
          const SizedBox(height: 10),
          TombolKedua(label: 'Batal', onPressed: () => Navigator.pop(ctx, false)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final id = await jalankan(context, () => s.tukarVoucher(nominal));
    if (id == null || !mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => VoucherPage(id: id)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Column(
      children: [
        Container(
          color: AppColors.hijauTua,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Poin EcoBankmu', style: TextStyle(color: AppColors.hijauPucat, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text('${angka(s.poinTersedia)} Poin', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text('Setara ${rupiah(s.poinTersedia * 100)} · 1 poin = Rp100', style: const TextStyle(color: AppColors.hijauPucat, fontSize: 12)),
                        ],
                      ),
                    ),
                    if (s.ditahanSaya > 0)
                      Pill('${s.ditahanSaya} poin ditahan', bg: AppColors.hijauSedang, fg: Colors.white),
                  ],
                ),
                const SizedBox(height: 16),
                TabSegmen(
                  label: const ['Voucher Kopdes', 'Tarik Tunai'],
                  aktif: _tab,
                  gelap: true,
                  onPilih: (i) => setState(() => _tab = i),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              if (_tab == 0) ..._isiVoucher(s) else ..._isiTarik(s),
              const SizedBox(height: 18),
              const LabelSeksi('Mutasi poin'),
              const SizedBox(height: 8),
              Kartu(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Column(
                  children: [
                    for (var i = 0; i < s.mutasi.length && i < 6; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: i < s.mutasi.length - 1 && i < 5
                              ? const Border(bottom: BorderSide(color: Color(0xFFEEF2EE)))
                              : null,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s.mutasi[i].judul, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                  Text(s.mutasi[i].ket, style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                                ],
                              ),
                            ),
                            Text(
                              s.mutasi[i].delta > 0 ? '+${s.mutasi[i].delta}' : '${s.mutasi[i].delta}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: s.mutasi[i].delta > 0 ? AppColors.hijauStatus : const Color(0xFF9A3412),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _isiVoucher(AppState s) {
    final saya = s.voucherSaya;
    return [
      Kartu(
        color: AppColors.kopdesBg,
        borderColor: AppColors.kopdesGaris,
        padding: const EdgeInsets.all(14),
        child: const Row(
          children: [
            Icon(Icons.storefront_outlined, color: Color(0xFF9A4A07)),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Kopdes Merah Putih · Desa Sukamaju', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF5C3305))),
                  SizedBox(height: 2),
                  Text('Voucher berlaku untuk belanja kebutuhan harian di koperasi desamu.', style: TextStyle(fontSize: 11, height: 1.4, color: AppColors.kopdes)),
                ],
              ),
            ),
          ],
        ),
      ),
      if (saya.isNotEmpty) ...[
        const SizedBox(height: 16),
        const LabelSeksi('Voucher saya'),
        const SizedBox(height: 8),
        for (final v in saya)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Kartu(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VoucherPage(id: v.id))),
              borderColor: v.terpakai ? AppColors.garis : AppColors.hijau,
              borderWidth: 1.5,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.terpakai ? 'SUDAH DIPAKAI' : 'AKTIF',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: v.terpakai ? AppColors.teksAbu : AppColors.hijauTeks),
                        ),
                        Text('Belanja Kopdes ${rupiah(v.nominal)}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        Text('Berlaku s.d. ${tglPendek(v.berlakuSampai)} · ${v.kode}', style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                      ],
                    ),
                  ),
                  const Pill('Pakai', bg: AppColors.hijauMuda, fg: AppColors.hijauTua),
                ],
              ),
            ),
          ),
      ],
      const SizedBox(height: 16),
      const LabelSeksi('Tukar poin jadi voucher'),
      const SizedBox(height: 8),
      for (final n in _nominalVoucher)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _KartuNominal(
            nominal: n,
            cukup: s.poinTersedia >= n ~/ 100,
            onTukar: () => _tukar(n),
          ),
        ),
    ];
  }

  List<Widget> _isiTarik(AppState s) {
    final aktif = s.pencairanAktifSaya;
    if (aktif != null) return [_statusPencairan(aktif)];

    final tersedia = s.poinTersedia;
    final pilihan = <int>{
      if (tersedia >= 200) 200,
      if (tersedia >= 500) 500,
      if (tersedia >= 200) tersedia,
    }.toList()
      ..sort();
    final jumlah = _jumlah != null && pilihan.contains(_jumlah) ? _jumlah! : (pilihan.isEmpty ? 0 : pilihan.first);

    if (pilihan.isEmpty) {
      return const [
        KotakInfo('Minimal pencairan 200 poin (Rp20.000). Kumpulkan poin dari setoran berikutnya ya.', bg: AppColors.abuBg, fg: Color(0xFF3C4B40)),
      ];
    }
    return [
      const Text('Jumlah poin dicairkan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Row(
        children: [
          for (var i = 0; i < pilihan.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: _Opsi(
                aktif: jumlah == pilihan[i],
                onTap: () => setState(() => _jumlah = pilihan[i]),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${pilihan[i]} poin', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                    Text(rupiah(pilihan[i] * 100), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 16),
      const Text('Cara terima uang', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      for (final m in MetodeTerima.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Kartu(
            onTap: () => setState(() => _metode = m),
            radius: 14,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            color: _metode == m ? AppColors.hijauMuda : Colors.white,
            borderColor: _metode == m ? AppColors.hijau : AppColors.garisInput,
            borderWidth: _metode == m ? 1.5 : 1,
            child: Row(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: _metode == m ? AppColors.hijau : const Color(0xFFB8C7BB), width: _metode == m ? 6 : 1.5),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.judul, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      Text(m.keterangan, style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 4),
      const KotakInfo(
        'Pencairan dicatat di aplikasi, uangnya diserahkan langsung oleh pengelola (tanpa transfer otomatis). Poin ditahan sampai uang diserahkan.',
        bg: AppColors.abuBg,
        fg: Color(0xFF3C4B40),
      ),
      const SizedBox(height: 14),
      TombolUtama(
        label: 'Ajukan Pencairan ${rupiah(jumlah * 100)}',
        memuat: _memuat,
        onPressed: () async {
          setState(() => _memuat = true);
          final id = await jalankan(context, () => s.ajukanPencairan(jumlah, _metode));
          if (!mounted) return;
          setState(() => _memuat = false);
          if (id != null) toast(context, 'Pencairan $id diajukan');
        },
      ),
    ];
  }

  Widget _statusPencairan(Pencairan p) {
    final disetujui = p.status == StatusPencairan.disetujui;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Kartu(
          borderColor: AppColors.hijau,
          borderWidth: 1.5,
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: disetujui ? AppColors.biruBg : AppColors.hijauBg, shape: BoxShape.circle),
                child: Icon(disetujui ? Icons.verified_outlined : Icons.hourglass_top, color: disetujui ? AppColors.biru : AppColors.hijauBar),
              ),
              const SizedBox(height: 8),
              Text(disetujui ? 'Pencairan disetujui' : 'Pencairan diajukan', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(rupiah(p.rupiah), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.hijauTua)),
              Text('${p.poin} poin ditahan sampai uang diserahkan', style: const TextStyle(fontSize: 12, color: AppColors.teksAbu)),
              const SizedBox(height: 8),
              disetujui
                  ? const Pill('Siap diserahkan', bg: AppColors.biruBg, fg: AppColors.biru)
                  : const Pill('Menunggu diproses admin', bg: AppColors.kuningBg, fg: AppColors.kuning),
              const SizedBox(height: 14),
              QrKode(p.id, ukuran: 150),
              const SizedBox(height: 10),
              BarisInfo('Kode pencairan', p.id, tebal: true),
              BarisInfo('Cara terima', p.metode.judul),
              BarisInfo('Diajukan', tglJam(p.dibuat)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TombolUtama(
          label: 'Simpan bukti (QR) ke Galeri',
          icon: Icons.download,
          onPressed: () => toast(context, 'Bukti pencairan ${p.id} disimpan ke Galeri'),
        ),
        const SizedBox(height: 10),
        const KotakInfo(
          'Tunjukkan kode/QR saat menerima uang. Setelah admin menandai sudah diserahkan, poin resmi terpotong dari saldomu.',
          bg: AppColors.abuBg,
          fg: Color(0xFF3C4B40),
        ),
      ],
    );
  }
}

class _KartuNominal extends StatelessWidget {
  const _KartuNominal({required this.nominal, required this.cukup, required this.onTukar});

  final int nominal;
  final bool cukup;
  final VoidCallback onTukar;

  @override
  Widget build(BuildContext context) {
    return Kartu(
      padding: EdgeInsets.zero,
      radius: 16,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 92,
              color: AppColors.hijauTua,
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Rp', style: TextStyle(fontSize: 10, color: AppColors.hijauPucat)),
                  Text('${nominal ~/ 1000}rb', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Belanja Kopdes ${rupiah(nominal)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          Text('${nominal ~/ 100} Poin', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.hijauTeks)),
                          Text(cukup ? 'Berlaku 30 hari' : 'Poin belum cukup', style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: cukup ? onTukar : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.hijau,
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Tukar'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Opsi extends StatelessWidget {
  const _Opsi({required this.aktif, required this.onTap, required this.child});

  final bool aktif;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: aktif ? AppColors.hijauMuda : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: aktif ? AppColors.hijau : AppColors.garisInput, width: aktif ? 1.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          height: 64,
          child: DefaultTextStyle.merge(
            style: TextStyle(color: aktif ? AppColors.hijauTua : const Color(0xFF3C4B40)),
            child: child,
          ),
        ),
      ),
    );
  }
}
