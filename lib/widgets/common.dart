import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../theme.dart';

/// Notifikasi singkat di bawah layar.
void toast(BuildContext context, String pesan, {bool galat = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: Duration(milliseconds: galat ? 3600 : 2400),
        backgroundColor: galat ? AppColors.merah : AppColors.teks,
        content: Row(
          children: [
            Icon(galat ? Icons.error_outline : Icons.check_circle, color: galat ? Colors.white : const Color(0xFF86EFAC), size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(pesan)),
          ],
        ),
      ),
    );
}

/// Menjalankan aksi ke database; error ditampilkan sebagai toast merah.
Future<T?> jalankan<T>(BuildContext context, Future<T> Function() kerja, {String? sukses}) async {
  try {
    final hasil = await kerja();
    if (sukses != null && context.mounted) toast(context, sukses);
    return hasil;
  } catch (e) {
    if (context.mounted) toast(context, pesanGalat(e), galat: true);
    return null;
  }
}

/// Buka tautan di aplikasi/tab lain (Google Maps, WhatsApp).
Future<void> bukaUrl(BuildContext context, String url) async {
  try {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) toast(context, 'Tidak bisa membuka tautan', galat: true);
  } catch (_) {
    if (context.mounted) toast(context, 'Tidak bisa membuka tautan', galat: true);
  }
}

Future<void> bukaMaps(BuildContext context, {double? lat, double? lng, String alamat = ''}) {
  final url = (lat != null && lng != null)
      ? 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'
      : 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(alamat)}';
  return bukaUrl(context, url);
}

Future<void> bukaWhatsApp(BuildContext context, String hp, String pesan) {
  var n = hp.replaceAll(RegExp(r'[^0-9]'), '');
  if (n.startsWith('0')) n = '62${n.substring(1)}';
  return bukaUrl(context, 'https://wa.me/$n?text=${Uri.encodeComponent(pesan)}');
}

/// Kartu putih dengan sudut membulat.
class Kartu extends StatelessWidget {
  const Kartu({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = Colors.white,
    this.borderColor = AppColors.garis,
    this.borderWidth = 1,
    this.radius = 18,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: borderColor, width: borderWidth),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.teks, {super.key, required this.bg, required this.fg});

  final String teks;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        teks,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.labelLain});

  final StatusSetoran status;
  final String? labelLain;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case StatusSetoran.diajukan:
        return Pill(labelLain ?? 'Diajukan', bg: AppColors.kuningBg, fg: AppColors.kuning);
      case StatusSetoran.dijemput:
        return Pill(labelLain ?? 'Dijemput', bg: AppColors.biruBg, fg: AppColors.biru);
      case StatusSetoran.selesai:
        return Pill(labelLain ?? 'Selesai', bg: AppColors.hijauBg, fg: AppColors.hijauStatus);
    }
  }
}

/// Bar 3 tahap: Diajukan - Dijemput - Selesai.
class ProgressStatus extends StatelessWidget {
  const ProgressStatus(this.status, {super.key});

  final StatusSetoran status;

  @override
  Widget build(BuildContext context) {
    final tahap = status.index;
    const warna = [AppColors.kuningBar, AppColors.biruBar, AppColors.hijauBar];
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 5,
              decoration: BoxDecoration(
                color: i <= tahap ? warna[i] : const Color(0xFFDDE6DE),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class TombolUtama extends StatelessWidget {
  const TombolUtama({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.warna = AppColors.hijau,
    this.memuat = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color warna;
  final bool memuat;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: warna,
      foregroundColor: Colors.white,
      disabledBackgroundColor: memuat ? warna : AppColors.garis,
      disabledForegroundColor: memuat ? Colors.white : AppColors.teksAbu,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    );
    final aksi = memuat ? null : onPressed;
    if (memuat) {
      return SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton(
          onPressed: null,
          style: style,
          child: const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: icon == null
          ? FilledButton(onPressed: aksi, style: style, child: Text(label))
          : FilledButton.icon(
              onPressed: aksi,
              style: style,
              icon: Icon(icon, size: 18),
              label: Text(label),
            ),
    );
  }
}

class TombolKedua extends StatelessWidget {
  const TombolKedua({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.warna = AppColors.teks,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      foregroundColor: warna,
      side: BorderSide(color: warna == AppColors.teks ? AppColors.garisInput : warna, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    );
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: icon == null
          ? OutlinedButton(onPressed: onPressed, style: style, child: Text(label))
          : OutlinedButton.icon(
              onPressed: onPressed,
              style: style,
              icon: Icon(icon, size: 18),
              label: Text(label),
            ),
    );
  }
}

class KategoriIkon extends StatelessWidget {
  const KategoriIkon(this.kategori, {super.key, this.size = 40});

  final Kategori kategori;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: kategori.tint,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(kategori.icon, color: kategori.ink, size: size * 0.5),
    );
  }
}

class LabelSeksi extends StatelessWidget {
  const LabelSeksi(this.teks, {super.key, this.trailing});

  final String teks;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            teks.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.teksAbu,
              letterSpacing: 0.4,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class BarisInfo extends StatelessWidget {
  const BarisInfo(this.label, this.nilai, {super.key, this.tebal = false, this.warnaNilai});

  final String label;
  final String nilai;
  final bool tebal;
  final Color? warnaNilai;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.teksAbu)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              nilai,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: tebal ? 14 : 13,
                fontWeight: tebal ? FontWeight.w800 : FontWeight.w600,
                color: warnaNilai ?? AppColors.teks,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar inisial bulat.
class Avatar extends StatelessWidget {
  const Avatar(this.inisial, {super.key, this.bg = AppColors.hijau, this.fg = Colors.white, this.size = 44});

  final String inisial;
  final Color bg;
  final Color fg;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(
        inisial,
        style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: size * 0.33),
      ),
    );
  }
}

/// Kotak angka di header hijau (Petugas/Admin).
class StatKotak extends StatelessWidget {
  const StatKotak({super.key, required this.nilai, required this.label});

  final String nilai;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.hijauGelap,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nilai, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.hijauPucat, fontSize: 11)),
        ],
      ),
    );
  }
}

/// Header hijau dengan avatar, nama, dan konten tambahan (dipakai Petugas & Admin).
class HeaderHijau extends StatelessWidget {
  const HeaderHijau({
    super.key,
    required this.inisial,
    required this.judul,
    required this.sub,
    this.trailing,
    this.bawah,
    this.onAvatar,
  });

  final String inisial;
  final String judul;
  final String sub;
  final Widget? trailing;
  final Widget? bawah;
  final VoidCallback? onAvatar;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.hijauTua,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: onAvatar,
                  child: Avatar(inisial, bg: Colors.white, fg: AppColors.hijauTua),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(judul, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(sub, style: const TextStyle(color: AppColors.hijauPucat, fontSize: 12)),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            if (bawah != null) ...[const SizedBox(height: 16), bawah!],
          ],
        ),
      ),
    );
  }
}

/// Tab bersegmen sederhana (tanpa dependensi tambahan).
class TabSegmen extends StatelessWidget {
  const TabSegmen({
    super.key,
    required this.label,
    required this.aktif,
    required this.onPilih,
    this.gelap = false,
  });

  final List<String> label;
  final int aktif;
  final ValueChanged<int> onPilih;
  final bool gelap; // true: di atas latar hijau

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: gelap ? const EdgeInsets.all(6) : EdgeInsets.zero,
      decoration: gelap
          ? BoxDecoration(color: AppColors.hijauGelap, borderRadius: BorderRadius.circular(16))
          : null,
      child: Row(
        children: [
          for (var i = 0; i < label.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Material(
                color: i == aktif
                    ? (gelap ? Colors.white : AppColors.hijauTua)
                    : (gelap ? Colors.transparent : Colors.white),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: gelap
                      ? BorderSide.none
                      : BorderSide(color: i == aktif ? AppColors.hijauTua : AppColors.garisInput),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onPilih(i),
                  child: SizedBox(
                    height: 42,
                    child: Center(
                      child: Text(
                        label[i],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: i == aktif
                              ? (gelap ? AppColors.hijauTua : Colors.white)
                              : (gelap ? Colors.white : const Color(0xFF3C4B40)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kotak info kecil berwarna.
class KotakInfo extends StatelessWidget {
  const KotakInfo(this.teks, {super.key, this.bg = AppColors.hijauMuda, this.fg = const Color(0xFF24452B), this.icon = Icons.info_outline});

  final String teks;
  final Color bg;
  final Color fg;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 10),
          Expanded(child: Text(teks, style: TextStyle(fontSize: 12, height: 1.5, color: fg))),
        ],
      ),
    );
  }
}

/// Kotak centang besar (konfirmasi).
class KotakCentang extends StatelessWidget {
  const KotakCentang({
    super.key,
    required this.nilai,
    required this.onUbah,
    required this.judul,
    this.sub,
  });

  final bool nilai;
  final ValueChanged<bool> onUbah;
  final String judul;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    return Kartu(
      onTap: () => onUbah(!nilai),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      color: nilai ? AppColors.hijauMuda : Colors.white,
      borderColor: nilai ? AppColors.hijau : AppColors.garisInput,
      borderWidth: 1.5,
      radius: 14,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: nilai ? AppColors.hijau : Colors.white,
              borderRadius: BorderRadius.circular(7),
              border: nilai ? null : Border.all(color: const Color(0xFFB8C7BB), width: 1.5),
            ),
            child: nilai ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                if (sub != null) ...[
                  const SizedBox(height: 2),
                  Text(sub!, style: const TextStyle(fontSize: 12, height: 1.4, color: AppColors.teksAbu)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol −/+ dengan nilai di tengah.
class Stepper2 extends StatelessWidget {
  const Stepper2({super.key, required this.teks, required this.onKurang, required this.onTambah, this.lebarTeks = 80});

  final String teks;
  final VoidCallback? onKurang;
  final VoidCallback? onTambah;
  final double lebarTeks;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _btn(Icons.remove, onKurang, false),
        SizedBox(
          width: lebarTeks,
          child: Text(teks, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        ),
        _btn(Icons.add, onTambah, true),
      ],
    );
  }

  Widget _btn(IconData icon, VoidCallback? onTap, bool utama) {
    return Material(
      color: utama ? AppColors.hijau : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: utama ? BorderSide.none : const BorderSide(color: AppColors.garisInput),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 18, color: utama ? Colors.white : AppColors.teks),
        ),
      ),
    );
  }
}

/// QR code asli (bisa dipindai kasir Kopdes / petugas).
class QrKode extends StatelessWidget {
  const QrKode(this.data, {super.key, this.ukuran = 176});

  final String data;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.garis),
      ),
      child: QrImageView(
        data: data,
        version: QrVersions.auto,
        padding: EdgeInsets.zero,
        backgroundColor: Colors.white,
      ),
    );
  }
}

/// Lembar bawah dengan judul (dipakai di Profil, Bagi Tugas, dsb.).
Future<T?> bukaLembar<T>(BuildContext context, {required String judul, required WidgetBuilder isi}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.garisInput, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 14),
              Text(judul, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Builder(builder: isi),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Dialog konfirmasi keluar.
Future<bool> konfirmasiKeluar(BuildContext context, String pesan) async {
  final hasil = await bukaLembar<bool>(
    context,
    judul: 'Keluar dari akun?',
    isi: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(pesan, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.teksAbu)),
        const SizedBox(height: 16),
        TombolUtama(label: 'Ya, Keluar', warna: AppColors.merah, onPressed: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 10),
        TombolKedua(label: 'Batal', onPressed: () => Navigator.pop(ctx, false)),
      ],
    ),
  );
  return hasil ?? false;
}

/// Baris menu di halaman profil.
class MenuBaris extends StatelessWidget {
  const MenuBaris({super.key, required this.icon, required this.judul, required this.sub, required this.onTap, this.garisBawah = true});

  final IconData icon;
  final String judul;
  final String sub;
  final VoidCallback onTap;
  final bool garisBawah;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: garisBawah ? const Border(bottom: BorderSide(color: Color(0xFFEEF2EE))) : null,
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.hijauTeks, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(judul, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(sub, style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.teksAbu),
          ],
        ),
      ),
    );
  }
}

/// Form ubah PIN (tersimpan di Supabase Auth).
Widget formUbahPin(BuildContext ctx) => const _FormUbahPin();

class _FormUbahPin extends StatefulWidget {
  const _FormUbahPin();

  @override
  State<_FormUbahPin> createState() => _FormUbahPinState();
}

class _FormUbahPinState extends State<_FormUbahPin> {
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _ulang = TextEditingController();
  bool _memuat = false;

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _ulang.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_baru.text.length != 6 || int.tryParse(_baru.text) == null) {
      toast(context, 'PIN baru harus 6 digit angka', galat: true);
      return;
    }
    if (_baru.text != _ulang.text) {
      toast(context, 'Ulangi PIN baru belum sama', galat: true);
      return;
    }
    setState(() => _memuat = true);
    final ok = await jalankan(context, () async {
      await AppScope.read(context).ubahPin(_lama.text, _baru.text);
      return true;
    });
    if (!mounted) return;
    setState(() => _memuat = false);
    if (ok == true) {
      toast(context, 'PIN berhasil diubah');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration dek(String label) => InputDecoration(labelText: label, counterText: '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(controller: _lama, obscureText: true, maxLength: 6, keyboardType: TextInputType.number, decoration: dek('PIN lama')),
        const SizedBox(height: 10),
        TextField(controller: _baru, obscureText: true, maxLength: 6, keyboardType: TextInputType.number, decoration: dek('PIN baru (6 digit)')),
        const SizedBox(height: 10),
        TextField(controller: _ulang, obscureText: true, maxLength: 6, keyboardType: TextInputType.number, decoration: dek('Ulangi PIN baru')),
        const SizedBox(height: 16),
        TombolUtama(label: 'Simpan PIN', memuat: _memuat, onPressed: _simpan),
      ],
    );
  }
}
