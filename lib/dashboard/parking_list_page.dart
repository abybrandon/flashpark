import 'dart:io';
import 'package:flashpark/model/parking_model.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart'; 
import 'parking_form_page.dart'; // Pastikan import halaman form-nya benar

class ParkingListPage extends StatelessWidget {
  const ParkingListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Riwayat Parkir")),
      
      // 1. TAMBAHKAN TOMBOL MENGAMBANG (FAB) DI SINI
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ParkingFormPage()),
          );
        },
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.white),
      ),

      body: ValueListenableBuilder(
        valueListenable: Hive.box<ParkingModel>('parking_box').listenable(),
        builder: (context, Box<ParkingModel> box, _) {
          
          // 2. TAMPILAN JIKA DATABASE KOSONG
          if (box.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.directions_car_filled_outlined, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  const Text(
                    "Belum ada riwayat parkir.",
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  // Tombol Tambah di tengah layar
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ParkingFormPage()),
                      );
                    },
                    icon: const Icon(Icons.add_a_photo, color: Colors.white),
                    label: const Text("Tambah Parkir", style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                  )
                ],
              ),
            );
          }

          // 3. TAMPILAN JIKA ADA DATANYA
          final parkingList = box.values.toList().reversed.toList();

          return ListView.builder(
            itemCount: parkingList.length,
            // Tambahkan padding bawah biar list paling bawah tidak tertutup tombol FAB
            padding: const EdgeInsets.only(bottom: 80), 
            itemBuilder: (context, index) {
              final parking = parkingList[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(parking.photoPath),
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (_,__,___) => const Icon(Icons.broken_image),
                    ),
                  ),
                  title: Text("Lantai ${parking.floor} - ${parking.block}"),
                  subtitle: Text(DateFormat('dd MMM yyyy, HH:mm').format(parking.entryTime)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ParkingDetailPage(parking: parking),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ... (HALAMAN DETAIL PARKIR TETAP SAMA SEPERTI KODEMU SEBELUMNYA) ...
// --- HALAMAN DETAIL PARKIR ---
class ParkingDetailPage extends StatelessWidget {
  final ParkingModel parking;

  const ParkingDetailPage({super.key, required this.parking});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Detail Lokasi")),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Foto Besar
            SizedBox(
              width: double.infinity,
              height: 400,
              child: Image.file(
                File(parking.photoPath),
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Lantai ${parking.floor}",
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "Blok ${parking.block}",
                    style: const TextStyle(fontSize: 22, color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 10),
                  
                  // Info Waktu
                  _buildInfoRow(Icons.access_time, "Waktu Masuk", 
                    DateFormat('HH:mm').format(parking.entryTime)),
                  
                  const SizedBox(height: 15),
                  
                 
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.grey),
        const SizedBox(width: 10),
        Text("$label: ", style: const TextStyle(fontSize: 16)),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }
}