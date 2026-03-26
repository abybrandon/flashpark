import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flashpark/theme.dart';
import 'package:flashpark/model/parking_model.dart';
import 'package:flashpark/dashboard/parking_detail_page.dart';
import 'package:intl/intl.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  String _formatCurrency(int amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  // LOGIKA BARU: Widget Gambar Dinamis untuk menangani Hardcode & Real Data
  Widget _buildDynamicImage(String path, {double? width, double? height}) {
    if (path.startsWith('images/')) {
      // Jika path diawali 'images/', ambil dari Aset (Data Hardcode Admin)
      return Image.asset(
        path,
        width: width,
        height: height,
        fit: BoxFit.cover,
      );
    } else {
      // Jika bukan, ambil dari Memori HP (Data User Asli)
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
    // --- LOGIKA MULTI-USER: AMBIL BOX SPESIFIK USER ---
    final sessionBox = Hive.box('settings_box');
    String userEmail = sessionBox.get('currentUserEmail', defaultValue: 'guest');
    
    // Sesuaikan nama box dengan format saat login (titik jadi underscore)
    String userBoxName = 'parking_${userEmail.replaceAll('.', '_')}';

    return Scaffold(
      backgroundColor: basicColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        // Judul Berganti Jadi Search Bar saat icon search diklik
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: "Cari lantai, blok, atau alamat...",
                  hintStyle: TextStyle(color: Colors.white38, fontSize: 14),
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.toLowerCase();
                  });
                },
              )
            : const Text("Semua Riwayat Parkir"),
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchQuery = "";
                }
              });
            },
            icon: Icon(_isSearching ? Icons.close : Icons.search),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: ValueListenableBuilder(
        // LISTEN PADA BOX MILIK USER YANG LOGIN SAJA
        valueListenable: Hive.box<ParkingModel>(userBoxName).listenable(),
        builder: (context, Box<ParkingModel> box, _) {
          // FILTERING LOGIC
          final List<ParkingModel> historyList = box.values
              .where((p) => p.isFinished) // Hanya yang sudah selesai parkir
              .where((p) {
                final floorMatch = p.floor.toLowerCase().contains(_searchQuery);
                final blockMatch = p.block.toLowerCase().contains(_searchQuery);
                final typeMatch = p.vehicleType.toLowerCase().contains(_searchQuery);
                final addressMatch = p.address?.toLowerCase().contains(_searchQuery) ?? false;
                
                return floorMatch || blockMatch || typeMatch || addressMatch;
              })
              .toList()
              .reversed
              .toList();

          if (historyList.isEmpty) {
            return Center(
              child: Text(
                _isSearching ? "Hasil pencarian tidak ditemukan" : "Belum ada riwayat parkir", 
                style: const TextStyle(color: Colors.white38)
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            itemCount: historyList.length,
            itemBuilder: (context, index) {
              final p = historyList[index];
              IconData vehicleIcon = p.vehicleType.toLowerCase() == 'motor' 
                  ? Icons.motorcycle_rounded 
                  : Icons.directions_car_filled_rounded;

              return Padding(
                padding: const EdgeInsets.only(bottom: 15),
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context, 
                    MaterialPageRoute(builder: (c) => ParkingDetailPage(parking: p))
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF20201F),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: _isSearching && _searchQuery.isNotEmpty 
                          ? bgOrange.withOpacity(0.3) 
                          : Colors.transparent
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. FOTO THUMBNAIL LOKASI (MENGGUNAKAN LOGIKA DINAMIS)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: _buildDynamicImage(p.photoPath, width: 70, height: 70),
                        ),
                        const SizedBox(width: 15),
                        
                        // 2. DETAIL INFORMASI (LANTAI, ZONA, ALAMAT)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(vehicleIcon, color: bgOrange, size: 14),
                                  const SizedBox(width: 5),
                                  Text(
                                    p.floor, 
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              // INFO ZONA / PILAR
                              Text(
                                p.block.replaceAll('|', '•'), 
                                style: const TextStyle(color: Colors.white70, fontSize: 11),
                              ),
                              const SizedBox(height: 4),
                              
                              // BACA FIELD ADDRESS DARI MODEL
                              Row(
                                children: [
                                   Icon(Icons.location_on, color: bgOrange, size: 12),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      p.address ?? "Alamat tidak tersedia", 
                                      style:  TextStyle(
                                        color: bgOrange, 
                                        fontSize: 10, 
                                        fontWeight: FontWeight.w500
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              
                              const SizedBox(height: 6),
                              Text(
                                DateFormat('dd MMM yyyy, HH:mm').format(p.entryTime),
                                style: const TextStyle(color: Colors.white24, fontSize: 9),
                              ),
                            ],
                          ),
                        ),
                        
                        // 3. TOTAL HARGA
                        Text(
                          _formatCurrency(p.price),
                          style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}