import 'package:flutter/material.dart';

import '../../theme.dart';
import '../admin/admin_harga_page.dart';
import 'super_admin_laporan_page.dart';
import 'super_admin_users_page.dart';

class SuperAdminShell extends StatefulWidget {
  const SuperAdminShell({super.key});

  @override
  State<SuperAdminShell> createState() => _SuperAdminShellState();
}

class _SuperAdminShellState extends State<SuperAdminShell> {
  int _tab = 0;

  void _keTab(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          SuperAdminUsersPage(),
          SuperAdminLaporanPage(),
          AdminHargaPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _keTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.manage_accounts_outlined),
            selectedIcon: Icon(Icons.manage_accounts, color: AppColors.hijauTeks),
            label: 'Kelola User',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics, color: AppColors.hijauTeks),
            label: 'Laporan',
          ),
          NavigationDestination(
            icon: Icon(Icons.sell_outlined),
            selectedIcon: Icon(Icons.sell, color: AppColors.hijauTeks),
            label: 'Harga',
          ),
        ],
      ),
    );
  }
}