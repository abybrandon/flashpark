import 'dart:io';
import 'package:flashpark/auth/login_view.dart';
import 'package:flashpark/dashboard/flashconfirm_page.dart';
import 'package:flashpark/dashboard/parking_detail_page.dart';
import 'package:flashpark/history/history_page.dart';
import 'package:flashpark/profile/profile_page.dart'; 
import 'package:flutter/material.dart';
import 'package:flashpark/theme.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flashpark/model/parking_model.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  // 1. Helper Format Rupiah
  String _formatCurrency(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  // 2. Logika Hitung Estimasi Tarif
  int _calculateEstimation(DateTime entryTime, String type) {
    final duration = DateTime.now().difference(entryTime);
    int hours = duration.inHours;
    if (duration.inMinutes % 60 > 0 || hours == 0) hours++;

    if (type.toLowerCase() == 'motor') {
      return 2000 + (hours - 1) * 1000;
    } else {
      return 5000 + (hours - 1) * 3000;
    }
  }

  // 3. Fungsi Buka Google Maps
  Future<void> _openMap(double? lat, double? lng) async {
    if (lat == null || lng == null) return;
    final Uri url = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$lat,$lng',
    });
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  // 4. Widget Gambar Dinamis (Fix PathNotFoundException untuk Hardcode Data)
  Widget _buildDynamicImage(String path, {double? width, double? height}) {
    if (path.startsWith('images/')) {
      // Jika dari aset (Data Hardcode Admin)
      return Image.asset(
        path,
        width: width,
        height: height,
        fit: BoxFit.cover,
      );
    } else {
      // Jika dari memori HP (Data User Asli)
      return Image.file(
        File(path),
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: width,
          height: height,
          color: Colors.white10,
          child: const Icon(Icons.broken_image, color: Colors.white24),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // --- LOGIKA MULTI-USER DASHBOARD ---
    final sessionBox = Hive.box('settings_box');
    
    String userEmail = sessionBox.get('currentUserEmail', defaultValue: 'guest');
    String fullName = sessionBox.get('fullName', defaultValue: 'User');
    String firstName = fullName.split(' ').first;
    
    String userBoxName = 'parking_${userEmail.replaceAll('.', '_')}';

    return Scaffold(
      backgroundColor: basicColor,
      body: SafeArea(
        child: ValueListenableBuilder(
          valueListenable: Hive.box<ParkingModel>(userBoxName).listenable(),
          builder: (context, Box<ParkingModel> box, _) {
            final List<ParkingModel> allData = box.values.toList();
            final activeParkingList = allData.where((p) => !p.isFinished).toList();
            final ParkingModel? activeParking = activeParkingList.isNotEmpty ? activeParkingList.first : null;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HEADER
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Hello, $firstName!", style: const TextStyle(color: Colors.white38)),
                          Text(
                            activeParking != null ? "Parkir Sedang Aktif" : "Mau Parkir di Mana?",
                            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const ProfilePage())),
                        child: const CircleAvatar(
                          backgroundColor: Color(0xFF20201F),
                          child: Icon(Icons.person, color: Colors.white),
                        ),
                      )
                    ],
                  ),
                  
                  const SizedBox(height: 30),

                  if (activeParking != null)
                    _buildActiveParkingStatus(context, activeParking)
                  else
                    _buildParkingActionButtons(context),

                  const SizedBox(height: 35),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Riwayat Terakhir", 
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      if (allData.where((p) => p.isFinished).length > 4)
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const HistoryPage())),
                          child: Text("Lihat Semua", style: TextStyle(color: bgOrange)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  
                  if (allData.where((p) => p.isFinished).isEmpty)
                     const Padding(
                       padding: EdgeInsets.only(top: 20),
                       child: Center(child: Text("Belum ada riwayat parkir", style: TextStyle(color: Colors.white24))),
                     )
                  else
                    ...allData
                        .where((p) => p.isFinished)
                        .toList()
                        .reversed
                        .take(4)
                        .map((p) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GestureDetector(
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => ParkingDetailPage(parking: p))),
                                child: _buildSimpleHistoryCard(p),
                              ),
                            )),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildActiveParkingStatus(BuildContext context, ParkingModel parking) {
    IconData vehicleIcon = parking.vehicleType.toLowerCase() == 'motor' 
        ? Icons.motorcycle_rounded 
        : Icons.directions_car_filled_rounded;

    int currentCost = _calculateEstimation(parking.entryTime, parking.vehicleType);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF20201F),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: bgOrange, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: _buildDynamicImage(parking.photoPath, height: 150, width: double.infinity),
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                flex: 2,
                child: Row(
                  children: [
                    Icon(vehicleIcon, color: bgOrange, size: 28),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(parking.floor, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                          Text(parking.block.split('|').last, style: const TextStyle(color: Colors.white54, fontSize: 10), overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (parking.latitude != null)
                IconButton(
                  onPressed: () => _openMap(parking.latitude, parking.longitude),
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), shape: BoxShape.circle, border: Border.all(color: Colors.blueAccent.withOpacity(0.5))),
                    child: const Icon(Icons.location_on, color: Colors.blueAccent, size: 20),
                  ),
                ),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(_formatCurrency(currentCost), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    const Text("Estimasi Biaya", style: TextStyle(color: Colors.white38, fontSize: 9)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white12, height: 30),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                parking.price = currentCost;
                parking.isFinished = true;
                parking.save();
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: const Text("SELESAI PARKIR", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParkingActionButtons(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: () => _initiateFlow(context, null),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 40),
            decoration: BoxDecoration(color: bgOrange, borderRadius: BorderRadius.circular(20)),
            child: const Column(
              children: [
                Icon(Icons.flash_on_rounded, size: 60, color: Colors.white),
                SizedBox(height: 10),
                Text("FLASH PARK", style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 2)),
                Text("Otomatis Deteksi Lokasi", style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            _buildSmallManualBtn(context, "Mobil", Icons.directions_car),
            const SizedBox(width: 15),
            _buildSmallManualBtn(context, "Motor", Icons.motorcycle),
          ],
        ),
      ],
    );
  }

  Widget _buildSmallManualBtn(BuildContext context, String label, IconData icon) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _initiateFlow(context, label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(color: const Color(0xFF20201F), borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white12)),
          child: Column(
            children: [
              Icon(icon, color: bgOrange),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _initiateFlow(BuildContext context, String? type) async {
    final settingsBox = Hive.box('settings_box');
    await settingsBox.put('jenisKendaraan', type ?? 'Mobil');
    if (context.mounted) _showTutorialDialog(context);
  }

  void _showTutorialDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A19),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Tips Foto Lokasi", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 20),
            ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.asset('images/3.png', height: 180, fit: BoxFit.cover)),
            const SizedBox(height: 20),
            const Text("Pastikan nomor pilar terlihat jelas ya!", textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 13)),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: () { Navigator.pop(context); _showCameraSheet(context); }, style: ElevatedButton.styleFrom(backgroundColor: bgOrange), child: const Text("OKE, MENGERTI", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          ),
        ],
      ),
    );
  }

  void _showCameraSheet(BuildContext context) {
    final navigator = Navigator.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A19),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            const ListTile(title: Text("Pilih Sumber Foto", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: Colors.orange),
              title: const Text("Kamera", style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(ctx);
                final photo = await _getImage(ImageSource.camera);
                if (photo != null) navigator.push(MaterialPageRoute(builder: (c) => FlashConfirmPage(imageFile: photo)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: Colors.orange),
              title: const Text("Galeri", style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(ctx);
                final photo = await _getImage(ImageSource.gallery);
                if (photo != null) navigator.push(MaterialPageRoute(builder: (c) => FlashConfirmPage(imageFile: photo)));
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<File?> _getImage(ImageSource s) async {
    final photo = await ImagePicker().pickImage(source: s, imageQuality: 70);
    return photo != null ? File(photo.path) : null;
  }

  Widget _buildSimpleHistoryCard(ParkingModel p) {
    IconData icon = p.vehicleType.toLowerCase() == 'motor' ? Icons.motorcycle_rounded : Icons.directions_car_filled_rounded;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFF20201F), borderRadius: BorderRadius.circular(15)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: _buildDynamicImage(p.photoPath, width: 70, height: 70),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [Icon(icon, color: bgOrange, size: 14), const SizedBox(width: 5), Text(p.floor, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15))]),
                Text(p.block.replaceAll('|', '•'), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                Row(children: [ Icon(Icons.location_on, color: bgOrange, size: 10), const SizedBox(width: 4), Expanded(child: Text(p.address ?? "Lokasi GPS", style:  TextStyle(color: bgOrange, fontSize: 10, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis))]),
                const SizedBox(height: 6),
                Text(DateFormat('dd MMM yyyy, HH:mm').format(p.entryTime), style: const TextStyle(color: Colors.white24, fontSize: 9)),
              ],
            ),
          ),
          Text(_formatCurrency(p.price), style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }
}