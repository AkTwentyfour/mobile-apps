// =====================================================================
// main.dart
// Mobile Apps · Minggu 10 · Tugas: Direktori Pengguna
// Nama : Mohammad Fahmi
// Prodi: Sistem Informasi, FKI, Universitas Muhammadiyah Surakarta
//
// Persiapan: flutter pub add http
//
// Langkah yang dikerjakan:
//   LANGKAH 1 (modul 5.3): factory Pengguna.fromJson
//   LANGKAH 2 (modul 5.4): 2a ambilPengguna, 2b Future di initState, 2c FutureBuilder
//   LANGKAH 3 (modul 5.5): 3a ambilPostingan, 3b PostinganPage, 3c onTap
//   LANGKAH 4 (modul 5.6): tombol Coba lagi dan tarik untuk memuat ulang
//   LANGKAH 5 (modul 5.7): pencarian nama
//   LANGKAH 6 (modul 5.8): menulis postingan dengan POST
// =====================================================================

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const dasar = 'https://jsonplaceholder.typicode.com';

void main() {
  runApp(const DirektoriApp());
}

class DirektoriApp extends StatelessWidget {
  const DirektoriApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Direktori',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const DaftarPenggunaPage(),
    );
  }
}

// ---------------------------------------------------------------------
// MODEL
// ---------------------------------------------------------------------

class Post {
  const Post({required this.id, required this.judul, required this.isi});

  final int id;
  final String judul;
  final String isi;

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id'] as int,
      judul: json['title'] as String,
      isi: json['body'] as String,
    );
  }
}

class Pengguna {
  const Pengguna({
    required this.id,
    required this.nama,
    required this.email,
    required this.kota,
    required this.perusahaan,
  });

  final int id;
  final String nama;
  final String email;
  final String kota; // dari address.city
  final String perusahaan; // dari company.name

  // LANGKAH 1: ubah Map JSON (termasuk yang bersarang) menjadi Pengguna.
  factory Pengguna.fromJson(Map<String, dynamic> json) {
    return Pengguna(
      id: json['id'] as int,
      nama: json['name'] as String,
      email: json['email'] as String,
      kota: json['address']['city'] as String,
      perusahaan: json['company']['name'] as String,
    );
  }
}

// ---------------------------------------------------------------------
// API
// ---------------------------------------------------------------------

// LANGKAH 2a: ambil /users, periksa status, urai menjadi List<Pengguna>.
Future<List<Pengguna>> ambilPengguna() async {
  try {
    final response = await http
        .get(Uri.parse('$dasar/users'), headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Server menjawab ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as List;
    return data
        .map((e) => Pengguna.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (e) {
    debugPrint('ambilPengguna: $e'); // pesan teknis ke konsol
    throw Exception('Gagal memuat. Periksa koneksi internet.');
  }
}

// LANGKAH 3a: ambil /users/$idPengguna/posts, urai menjadi List<Post>.
Future<List<Post>> ambilPostingan(int idPengguna) async {
  try {
    final response = await http
        .get(
          Uri.parse('$dasar/users/$idPengguna/posts'),
          headers: {'Accept': 'application/json'},
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Server menjawab ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as List;
    return data.map((e) => Post.fromJson(e as Map<String, dynamic>)).toList();
  } catch (e) {
    debugPrint('ambilPostingan: $e');
    throw Exception('Gagal memuat. Periksa koneksi internet.');
  }
}

// LANGKAH 6a: kirim postingan baru dengan POST. Berhasil = 201 Created.
Future<Post> kirimPostingan(int idPengguna, String judul, String isi) async {
  final response = await http
      .post(
        Uri.parse('$dasar/posts'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({'title': judul, 'body': isi, 'userId': idPengguna}),
      )
      .timeout(const Duration(seconds: 10));
  if (response.statusCode != 201) {
    throw Exception('Server menjawab ${response.statusCode}');
  }
  return Post.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
}

// ---------------------------------------------------------------------
// WIDGET BANTU: keadaan error yang ramah dengan tombol Coba lagi
// ---------------------------------------------------------------------
class PesanGagal extends StatelessWidget {
  const PesanGagal({super.key, required this.onCobaLagi});

  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            const Text(
              'Gagal memuat data. Periksa koneksi internet Anda.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onCobaLagi, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// HALAMAN DAFTAR PENGGUNA
// ---------------------------------------------------------------------
class DaftarPenggunaPage extends StatefulWidget {
  const DaftarPenggunaPage({super.key});

  @override
  State<DaftarPenggunaPage> createState() => _DaftarPenggunaPageState();
}

class _DaftarPenggunaPageState extends State<DaftarPenggunaPage> {
  // LANGKAH 2b: Future dibuat sekali di initState, bukan di build.
  late Future<List<Pengguna>> _future;

  // LANGKAH 5a: kata kunci pencarian.
  String _kata = '';

  @override
  void initState() {
    super.initState();
    _future = ambilPengguna();
  }

  // LANGKAH 4a: Coba lagi dan tarik untuk memuat ulang.
  void _cobaLagi() {
    setState(() {
      _future = ambilPengguna();
    });
  }

  Future<void> _muatUlang() async {
    final baru = ambilPengguna();
    setState(() => _future = baru);
    try {
      await baru;
    } catch (_) {
      // error ditampilkan oleh FutureBuilder
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Direktori'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      // LANGKAH 5b: Column berisi kotak pencarian dan FutureBuilder.
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Cari nama',
              ),
              onChanged: (v) => setState(() => _kata = v),
            ),
          ),
          Expanded(
            // LANGKAH 2c: FutureBuilder tiga keadaan.
            child: FutureBuilder<List<Pengguna>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  // LANGKAH 5c: saring dulu daftarnya.
                  final kata = _kata.trim().toLowerCase();
                  final daftar = snapshot.data!
                      .where((p) => p.nama.toLowerCase().contains(kata))
                      .toList();

                  // LANGKAH 4c: tarik ke bawah untuk memuat ulang.
                  return RefreshIndicator(
                    onRefresh: _muatUlang,
                    child: daftar.isEmpty
                        ? ListView(
                            // ListView supaya tetap bisa ditarik.
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(32),
                                child: Text(
                                  snapshot.data!.isEmpty
                                      ? 'Belum ada pengguna.'
                                      : 'Tidak ada pengguna dengan nama "${_kata.trim()}".',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: daftar.length,
                            itemBuilder: (context, i) {
                              final p = daftar[i];
                              return ListTile(
                                leading: CircleAvatar(
                                  child: Text(p.nama.substring(0, 1)),
                                ),
                                title: Text(p.nama),
                                subtitle: Text('${p.email} · ${p.kota}'),
                                trailing: const Icon(Icons.chevron_right),
                                // LANGKAH 3c: buka postingan milik pengguna.
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PostinganPage(pengguna: p),
                                  ),
                                ),
                              );
                            },
                          ),
                  );
                } else if (snapshot.hasError) {
                  // LANGKAH 4b: pesan ramah dan tombol Coba lagi.
                  return PesanGagal(onCobaLagi: _cobaLagi);
                }
                return const Center(child: CircularProgressIndicator());
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// HALAMAN POSTINGAN MILIK SATU PENGGUNA
// ---------------------------------------------------------------------
class PostinganPage extends StatefulWidget {
  const PostinganPage({super.key, required this.pengguna});

  final Pengguna pengguna;

  @override
  State<PostinganPage> createState() => _PostinganPageState();
}

class _PostinganPageState extends State<PostinganPage> {
  // LANGKAH 3b: Future postingan disimpan di initState.
  late Future<List<Post>> _future;

  @override
  void initState() {
    super.initState();
    _future = ambilPostingan(widget.pengguna.id);
  }

  void _cobaLagi() {
    setState(() {
      _future = ambilPostingan(widget.pengguna.id);
    });
  }

  // LANGKAH 6c: buka formulir, tunggu hasil, tampilkan SnackBar id.
  Future<void> _tulis() async {
    final hasil = await Navigator.push<Post>(
      context,
      MaterialPageRoute(
        builder: (_) => TulisPostinganPage(idPengguna: widget.pengguna.id),
      ),
    );
    if (hasil == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Terkirim, id ${hasil.id}')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.pengguna.nama),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: FutureBuilder<List<Post>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            final daftar = snapshot.data!;
            if (daftar.isEmpty) {
              return const Center(child: Text('Belum ada postingan.'));
            }
            return ListView.separated(
              itemCount: daftar.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                return ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(daftar[i].judul),
                );
              },
            );
          } else if (snapshot.hasError) {
            return PesanGagal(onCobaLagi: _cobaLagi);
          }
          return const Center(child: CircularProgressIndicator());
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _tulis,
        tooltip: 'Tulis postingan',
        child: const Icon(Icons.edit),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// LANGKAH 6b: halaman TulisPostinganPage (formulir judul dan isi).
// ---------------------------------------------------------------------
class TulisPostinganPage extends StatefulWidget {
  const TulisPostinganPage({super.key, required this.idPengguna});

  final int idPengguna;

  @override
  State<TulisPostinganPage> createState() => _TulisPostinganPageState();
}

class _TulisPostinganPageState extends State<TulisPostinganPage> {
  final _formKey = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _isi = TextEditingController();
  bool _mengirim = false;

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _mengirim = true);
    try {
      final hasil = await kirimPostingan(
        widget.idPengguna,
        _judul.text.trim(),
        _isi.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, hasil);
    } catch (e) {
      debugPrint('kirimPostingan: $e');
      if (!mounted) return;
      setState(() => _mengirim = false);
      // LANGKAH 6: SnackBar "Gagal mengirim."
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Gagal mengirim.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tulis postingan'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _judul,
              decoration: const InputDecoration(
                labelText: 'Judul',
                hintText: 'Contoh: Belajar Flutter',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Judul wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _isi,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Isi',
                hintText: 'Tulis isi postingan',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                final teks = value?.trim() ?? '';
                if (teks.isEmpty) return 'Isi wajib diisi';
                if (teks.length < 10) return 'Isi minimal 10 karakter';
                return null;
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _mengirim ? null : _kirim,
              child: Text(_mengirim ? 'Mengirim…' : 'Kirim'),
            ),
          ],
        ),
      ),
    );
  }
}
