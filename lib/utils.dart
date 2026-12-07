/// Helper format angka, rupiah, dan tanggal (bahasa Indonesia).

String angka(num n) {
  final s = n.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}$b';
}

String rupiah(num n) => n < 0 ? '-Rp${angka(-n)}' : 'Rp${angka(n)}';

String kg(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

const _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String namaHari(DateTime d) => _hari[d.weekday - 1];
String namaBulan(DateTime d) => _bulan[d.month - 1];

String tglPendek(DateTime d) => '${namaHari(d)}, ${d.day} ${namaBulan(d)}';

String jam(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String tglJam(DateTime d) => '${tglPendek(d)} · ${jam(d)}';

/// "Hari ini", "Besok", "Kemarin", atau tanggal pendek.
String hariRelatif(DateTime d) {
  final now = DateTime.now();
  final a = DateTime(now.year, now.month, now.day);
  final b = DateTime(d.year, d.month, d.day);
  final selisih = b.difference(a).inDays;
  if (selisih == 0) return 'Hari ini';
  if (selisih == 1) return 'Besok';
  if (selisih == -1) return 'Kemarin';
  return tglPendek(d);
}

String waktuRelatif(DateTime d) {
  final hari = hariRelatif(d);
  return '$hari · ${jam(d)}';
}
