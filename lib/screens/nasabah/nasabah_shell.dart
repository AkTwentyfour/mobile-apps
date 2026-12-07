import 'package:flutter/material.dart';

import '../../theme.dart';
import 'beranda_page.dart';
import 'poin_page.dart';
import 'riwayat_page.dart';
import 'setor_page.dart';

/// Kerangka Nasabah: 4 menu bawah (Beranda, Setor, Poin, Riwayat).
class NasabahShell extends StatefulWidget {
  const NasabahShell({super.key});

  @override
  State<NasabahShell> createState() => _NasabahShellState();
}

class _NasabahShellState extends State<NasabahShell> {
  int _tab = 0;
  int _versiForm = 0; // ganti key agar form kosong lagi setelah mengajukan
  String? _baruId;

  void _keTab(int i) => setState(() {
        _tab = i;
        if (i != 3) _baruId = null;
      });

  void _setelahAjukan(String id) => setState(() {
        _baruId = id;
        _versiForm++;
        _tab = 3;
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          BerandaNasabahPage(keTab: _keTab),
          SetorPage(key: ValueKey(_versiForm), onTerkirim: _setelahAjukan),
          const PoinPage(),
          RiwayatPage(baruId: _baruId),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _keTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: AppColors.hijauTeks), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.add_circle_outline), selectedIcon: Icon(Icons.add_circle, color: AppColors.hijauTeks), label: 'Setor'),
          NavigationDestination(icon: Icon(Icons.confirmation_number_outlined), selectedIcon: Icon(Icons.confirmation_number, color: AppColors.hijauTeks), label: 'Poin'),
          NavigationDestination(icon: Icon(Icons.history), selectedIcon: Icon(Icons.history, color: AppColors.hijauTeks), label: 'Riwayat'),
        ],
      ),
    );
  }
}
