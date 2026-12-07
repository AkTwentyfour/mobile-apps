import 'package:flutter/material.dart';

import '../../theme.dart';
import 'daftar_tugas_page.dart';
import 'peta_rute_page.dart';
import 'profil_petugas_page.dart';

class PetugasShell extends StatefulWidget {
  const PetugasShell({super.key});

  @override
  State<PetugasShell> createState() => _PetugasShellState();
}

class _PetugasShellState extends State<PetugasShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          DaftarTugasPage(keProfil: () => setState(() => _tab = 2)),
          const PetaRutePage(),
          const ProfilPetugasPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment, color: AppColors.hijauTeks), label: 'Tugas'),
          NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map, color: AppColors.hijauTeks), label: 'Peta Rute'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: AppColors.hijauTeks), label: 'Profil'),
        ],
      ),
    );
  }
}
