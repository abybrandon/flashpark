import 'package:flashpark/dashboard/dashboard_page.dart';
import 'package:flashpark/history/history_page.dart';
import 'package:flashpark/profile/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flashpark/theme.dart'; // Pastikan path theme benar

// Import halaman-halaman kamu di sini
// import 'package:flashpark/dashboard/dashboard_page.dart';
// import 'package:flashpark/history/parking_list_page.dart';
// import 'package:flashpark/profile/profile_page.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  // List halaman kosong untuk masing-masing tab
  final List<Widget> _pages = [
   DashboardPage(),HistoryPage(),ProfilePage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: basicColor,
      body: _pages[_selectedIndex], // Menampilkan halaman sesuai index
      
      // Desain Bottom Navigation Bar sesuai referensi
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Colors.white12, width: 0.5)),
        ),
        child: BottomNavigationBar(
          backgroundColor: const Color(0xFF1A1A19), // Warna gelap sesuai gambar
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          selectedItemColor: bgWhite, // Warna oranye saat aktif
          unselectedItemColor: Colors.white38, // Warna abu-abu saat tidak aktif
          type: BottomNavigationBarType.fixed,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          items: [
            // Tab Kiri: Dashboard
            const BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_rounded),
              label: 'Dashboard',
            ),
            // Tab Tengah: Riwayat dengan indikator titik merah (opsional)
            BottomNavigationBarItem(
              icon: Stack(
                children: [
                  const Icon(Icons.history_rounded),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(1),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      constraints: const BoxConstraints(minWidth: 8, minHeight: 8),
                    ),
                  )
                ],
              ),
              label: 'History',
            ),
            // Tab Kanan: Profile
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}