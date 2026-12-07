import 'package:flutter/material.dart';

import '../../theme.dart';
import 'admin_beranda_page.dart';
import 'admin_harga_page.dart';
import 'admin_pencairan_page.dart';
import 'admin_tugas_page.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tab = 0;

  void _keTab(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          AdminBerandaPage(keTab: _keTab),
          const AdminTugasPage(),
          const AdminPencairanPage(),
          const AdminHargaPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _keTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: AppColors.hijauTeks), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups, color: AppColors.hijauTeks), label: 'Bagi Tugas'),
          NavigationDestination(icon: Icon(Icons.payments_outlined), selectedIcon: Icon(Icons.payments, color: AppColors.hijauTeks), label: 'Pencairan'),
          NavigationDestination(icon: Icon(Icons.sell_outlined), selectedIcon: Icon(Icons.sell, color: AppColors.hijauTeks), label: 'Harga'),
        ],
      ),
    );
  }
}
