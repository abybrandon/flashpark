import 'package:flashpark/auth/login_view.dart';
import 'package:flutter/material.dart';
import 'package:flashpark/theme.dart';
import 'package:flashpark/model/parking_model.dart';
import 'package:flashpark/history/history_page.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:geolocator/geolocator.dart'; 
import 'package:intl/intl.dart'; 

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  // FUNGSI: Format Mata Uang Rupiah agar rapi (Contoh: Rp 10.000)
  String _formatCurrency(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  // FUNGSI: Logika Hapus Akun Tanpa Error Box Closed
  // Alur: Navigasi ke Login -> Delay -> Hapus Box dari Memori
  Future<void> _handleDeleteAccount(BuildContext context, String userEmail, String userBoxName) async {
    try {
      final usersBox = Hive.box('users_box');
      final sessionBox = Hive.box('settings_box');

      // 1. PINDAH HALAMAN DULU (Agar ValueListenableBuilder berhenti mendengarkan box)
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context, 
          MaterialPageRoute(builder: (c) => const LoginPage()),
          (route) => false
        );
      }

      // 2. TUNGGU SEBENTAR (Beri waktu Flutter untuk menghancurkan widget ProfilePage)
      await Future.delayed(const Duration(milliseconds: 600));

      // 3. EKSEKUSI PENGHAPUSAN BOX DARI DISK
      if (Hive.isBoxOpen(userBoxName)) {
        final parkingBox = Hive.box<ParkingModel>(userBoxName);
        await parkingBox.clear(); // Bersihkan data
        await parkingBox.deleteFromDisk(); // Hapus file fisiknya (Otomatis Close)
      } else {
        // Jika karena suatu alasan box tertutup, buka lalu delete
        var boxToDel = await Hive.openBox<ParkingModel>(userBoxName);
        await boxToDel.deleteFromDisk();
      }

      // 4. HAPUS USER DARI DATABASE UTAMA
      await usersBox.delete(userEmail);

      // 5. BERSIHKAN SESSION LOGIN
      await sessionBox.delete('currentUserEmail');
      await sessionBox.delete('fullName');
      await sessionBox.delete('jenisKendaraan');

      debugPrint("Akun $userEmail dan box $userBoxName berhasil dimusnahkan.");
      
    } catch (e) {
      debugPrint("Error pas hapus akun: $e");
    }
  }

  // FUNGSI: Dialog Konfirmasi Hapus Akun (Warna Merah Alert)
  void _showDeleteConfirmation(BuildContext context, String userEmail, String userBoxName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A19),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Hapus Akun Permanen?", 
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
        ),
        content: const Text(
          "Tindakan ini tidak bisa dibatalkan. Seluruh riwayat parkir dan data profil kamu akan dihapus permanen dari sistem FlashPark.",
          style: TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("BATAL", style: TextStyle(color: Colors.white38)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Tutup dialog
              _handleDeleteAccount(context, userEmail, userBoxName);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text(
              "HAPUS SEKARANG", 
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
            ),
          ),
        ],
      ),
    );
  }

  // FUNGSI: Request Izin Lokasi GPS ke Sistem HP
  Future<void> _requestLocation(BuildContext context) async {
    LocationPermission permission;
    permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Izin lokasi ditolak")),
          );
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Izin lokasi diblokir permanen di pengaturan HP")),
        );
      }
      return;
    }

    if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
      if (context.mounted) {
        _showSuccessLocationPopup(context);
      }
    }
  }

  // FUNGSI: Dialog Sukses Jika Izin Lokasi Diberikan
  void _showSuccessLocationPopup(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A19),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_outline_rounded, color: Colors.greenAccent, size: 60),
            const SizedBox(height: 20),
            const Text(
              "Location Granted!",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 10),
            const Text(
              "FlashPark sekarang bisa mendeteksi lokasi parkir kamu dengan akurat.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: bgOrange,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
              ),
              child: const Text("MANTAP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // --- LOGIKA MULTI-USER: AMBIL DATA SESSION AKTIF ---
    final sessionBox = Hive.box('settings_box');
    String userEmail = sessionBox.get('currentUserEmail', defaultValue: 'guest@email.com');
    String fullName = sessionBox.get('fullName', defaultValue: 'User FlashPark');
    String defaultVehicle = sessionBox.get('jenisKendaraan', defaultValue: 'Mobil');

    // Tentukan nama box parkir user ini (sinkron dengan Dashboard/History)
    String userBoxName = 'parking_${userEmail.replaceAll('.', '_')}';

    return Scaffold(
      backgroundColor: basicColor,
      appBar: AppBar(
        title: const Text("Profil Pengguna"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      body: ValueListenableBuilder(
        // LISTEN KE BOX KHUSUS USER TERSEBUT (SISTEM MULTI-USER)
        valueListenable: Hive.box<ParkingModel>(userBoxName).listenable(),
        builder: (context, Box<ParkingModel> box, _) {
          // 1. Hitung total jumlah riwayat parkir
          final totalParking = box.values.where((p) => p.isFinished).length;

          // 2. Hitung total seluruh pengeluaran biaya parkir
          final int totalExpense = box.values
              .where((p) => p.isFinished)
              .fold(0, (sum, item) => sum + item.price);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // --- HEADER PROFILE (Avatar, Nama & Email) ---
                Center(
                  child: Column(
                    children: [
                      const CircleAvatar(
                        radius: 50,
                        backgroundColor: Color(0xFF20201F),
                        child: Icon(Icons.person, size: 50, color: Colors.white24),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        fullName, 
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      // TAMPILAN EMAIL USER
                      Text(
                        userEmail, 
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white38, fontSize: 13, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: bgOrange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: bgOrange.withOpacity(0.3))
                        ),
                        child: Text(
                          "Member Platinum", 
                          style: TextStyle(color: bgOrange, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // --- STATS CARD (Total Parkir & Tipe Kendaraan) ---
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF20201F),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem("Total Parkir", totalParking.toString()),
                      Container(width: 1, height: 40, color: Colors.white10),
                      _buildStatItem("Kendaraan", defaultVehicle),
                    ],
                  ),
                ),
                const SizedBox(height: 15),

                // --- TOTAL PENGELUARAN CARD (Logika Finance) ---
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF20201F), Color(0xFF2D2D2B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: bgOrange.withOpacity(0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.account_balance_wallet_outlined, color: bgOrange, size: 18),
                          const SizedBox(width: 8),
                          const Text(
                            "Total Pengeluaran Parkir",
                            style: TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _formatCurrency(totalExpense),
                        style: const TextStyle(
                          color: Colors.white, 
                          fontSize: 24, 
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),

                // --- MENU LIST UTAMA ---
                _buildMenuItem(
                  icon: Icons.history,
                  title: "Riwayat Parkir",
                  subtitle: "Lihat semua data parkir kamu",
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const HistoryPage())),
                ),
                _buildMenuItem(
                  icon: Icons.location_on_outlined,
                  title: "Pengaturan GPS",
                  subtitle: "Izin lokasi dan akurasi maps",
                  onTap: () => _requestLocation(context),
                ),
                _buildMenuItem(
                  icon: Icons.help_outline,
                  title: "Pusat Bantuan",
                  subtitle: "Butuh bantuan pakai FlashPark?",
                  onTap: () {},
                ),
                _buildMenuItem(
                  icon: Icons.info_outline,
                  title: "Tentang Aplikasi",
                  subtitle: "Versi 1.0.0 (2026)",
                  onTap: () {},
                ),

                const SizedBox(height: 20),
                const Divider(color: Colors.white10),
                const SizedBox(height: 10),

                // --- TOMBOL LOGOUT (Keluar Sesi) ---
                ListTile(
                  onTap: () async {
                    await sessionBox.delete('currentUserEmail');
                    await sessionBox.delete('fullName');
                    
                    if (context.mounted) {
                      Navigator.pushAndRemoveUntil(
                        context, 
                        MaterialPageRoute(builder: (c) => const LoginPage()),
                        (route) => false
                      );
                    }
                  },
                  leading: const Icon(Icons.logout, color: Colors.white38),
                  title: const Text(
                    "Keluar Akun", 
                    style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)
                  ),
                ),

                // --- TOMBOL HAPUS AKUN PERMANEN (Fitur Delete) ---
                ListTile(
                  onTap: () => _showDeleteConfirmation(context, userEmail, userBoxName),
                  leading: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
                  title: const Text(
                    "Hapus Akun Permanen", 
                    style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }

  // Helper Widget: Item Statistik
  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: bgOrange, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 5),
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 12)),
      ],
    );
  }

  // Helper Widget: Item Menu Bergaya Card
  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        tileColor: const Color(0xFF20201F),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: bgOrange),
        ),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 11)),
        trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white10, size: 16),
      ),
    );
  }
}