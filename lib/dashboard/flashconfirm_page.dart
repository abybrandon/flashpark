import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flashpark/theme.dart';
import 'package:flashpark/model/parking_model.dart';
import 'package:geolocator/geolocator.dart'; // Tambahan GPS
import 'package:geocoding/geocoding.dart';   // Tambahan Terjemah Alamat

class FlashConfirmPage extends StatefulWidget {
  final File imageFile; // Foto hasil jepretan kamera dari Dashboard
  const FlashConfirmPage({super.key, required this.imageFile});

  @override
  State<FlashConfirmPage> createState() => _FlashConfirmPageState();
}

class _FlashConfirmPageState extends State<FlashConfirmPage> {
  // Controller untuk input manual
  final _manualFloorController = TextEditingController();
  final _manualPillarController = TextEditingController();
  final _noteController = TextEditingController();

  // State untuk pilihan Chip
  String? _selectedFloorChip;
  String? _selectedZoneChip;
  bool _isSaving = false;

  // Variabel untuk GPS dan Alamat
  double? _lat;
  double? _lng;
  String _address = "Mencari lokasi...";

  // Opsi Data untuk Chips
  final List<String> _floorOptions = ["B1", "B2", "B3", "P1", "P2", "Lantai Dasar"];
  final List<Map<String, dynamic>> _zoneOptions = [
    {"label": "Merah", "color": Colors.red},
    {"label": "Hijau", "color": Colors.green},
    {"label": "Kuning", "color": Colors.yellow[700]},
    {"label": "Biru", "color": Colors.blue},
  ];

  @override
  void initState() {
    super.initState();
    _determinePosition(); // Panggil GPS saat halaman dibuka
  }

  @override
  void dispose() {
    _manualFloorController.dispose();
    _manualPillarController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // FUNGSI: Ambil Koordinat dan Terjemahkan ke Nama Jalan/Gedung
  Future<void> _determinePosition() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high
      );
      
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude, position.longitude
      );

      if (mounted) {
        setState(() {
          _lat = position.latitude;
          _lng = position.longitude;
          Placemark place = placemarks[0];
          // Format alamat: Nama Jalan, Kelurahan/Kecamatan
          _address = "${place.street}, ${place.subLocality}";
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _address = "Lokasi tidak terdeteksi (Cek GPS HP)");
      }
    }
  }

  // FUNGSI: Simpan Data ke Hive (VERSI MULTI-USER)
  Future<void> _confirmSave() async {
    if (!await widget.imageFile.exists()) return;

    setState(() => _isSaving = true);
    
    try {
      // 1. Ambil session untuk tahu siapa yang lagi login
      final sessionBox = Hive.box('settings_box');
      String userEmail = sessionBox.get('currentUserEmail', defaultValue: 'guest');
      String savedVehicle = sessionBox.get('jenisKendaraan', defaultValue: 'Mobil');

      // 2. Simpan gambar dari cache ke dokumen aplikasi agar tidak hilang
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'fp_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedImage = await widget.imageFile.copy('${appDir.path}/$fileName');

      // 3. Tentukan Nama Box DINAMIS sesuai user yang sedang login
      String userBoxName = 'parking_${userEmail.replaceAll('.', '_')}';
      final parkingBox = Hive.box<ParkingModel>(userBoxName);
      
      // 4. Tentukan nilai akhir (Prioritaskan Chip, baru manual)
      String finalFloor = _selectedFloorChip ?? _manualFloorController.text;
      String finalPillar = _manualPillarController.text;

      // 5. Buat Object Model
      final newParking = ParkingModel(
        floor: finalFloor.isEmpty ? "Lantai ?" : finalFloor,
        block: "Zona: ${_selectedZoneChip ?? '-'} | Pilar: ${finalPillar.isEmpty ? '-' : finalPillar}",
        photoPath: savedImage.path,
        entryTime: DateTime.now(),
        isFinished: false,
        notes: _noteController.text,
        price: 0,
        vehicleType: savedVehicle,
        latitude: _lat, // Simpan koordinat
        longitude: _lng, 
        address: _address, // Simpan alamat terjemahan
      );

      // 6. Push ke Box Spesifik milik user ini
      await parkingBox.add(newParking);

      if (mounted) {
        // Balik ke Dashboard dan kasih notif
        Navigator.of(context).popUntil((route) => route.isFirst); 
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Lokasi Parkir Berhasil Disimpan!"), 
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint("Error pas simpan: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: basicColor,
      appBar: AppBar(
        title: const Text("Konfirmasi Lokasi"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Preview Foto
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.file(
                widget.imageFile, 
                height: 180, 
                width: double.infinity, 
                fit: BoxFit.cover
              ),
            ),
            const SizedBox(height: 25),

            // Section Lantai
            _buildSectionTitle("Lantai"),
            _buildHorizontalScrollChips(_floorOptions, _selectedFloorChip, (val) {
              setState(() {
                _selectedFloorChip = val;
                if (val != null) _manualFloorController.clear();
              });
            }),
            _buildManualField("Atau ketik lantai manual...", _manualFloorController, (val) {
              if (val.isNotEmpty) setState(() => _selectedFloorChip = null);
            }),

            const SizedBox(height: 20),
            
            // Section Zona
            _buildSectionTitle("Zona"),
            _buildColorChips(),

            const SizedBox(height: 20),
            
            // Section Pilar
            _buildSectionTitle("Nomor Pilar"),
            _buildManualField("Contoh: B12 atau Pilar 09", _manualPillarController, (val) {}),

            const SizedBox(height: 20),
            
            // Section Catatan
            _buildSectionTitle("Catatan Tambahan"),
            _buildManualField("Dekat lift / Dekat tangga...", _noteController, (val) {}),

            const SizedBox(height: 25),

            // Info Kendaraan
            _buildSectionTitle("Kendaraan Terdeteksi"),
            _buildReadOnlyVehicleStatus(),

            const SizedBox(height: 20),

            // INFO LOKASI GPS (Diterjemahkan)
            _buildSectionTitle("Lokasi GPS Terdeteksi"),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.blueAccent, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _address,
                      style: const TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),
            
            // Tombol Simpan
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _confirmSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: bgOrange, 
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                ),
                child: _isSaving 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text(
                      "SIMPAN LOKASI", 
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16)
                    ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // --- WIDGET HELPERS ---

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 5),
      child: Text(
        title, 
        style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)
      ),
    );
  }

  Widget _buildReadOnlyVehicleStatus() {
    final settingsBox = Hive.box('settings_box');
    String savedVehicle = settingsBox.get('jenisKendaraan', defaultValue: 'Mobil');
    bool isMotor = savedVehicle.toLowerCase() == 'motor';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: const Color(0xFF20201F),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Icon(
            isMotor ? Icons.pedal_bike_rounded : Icons.directions_car_filled_rounded,
            color: bgOrange,
            size: 30,
          ),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(savedVehicle.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              const Text("Data otomatis dari profil FlashPark", style: TextStyle(color: Colors.white38, fontSize: 11)),
            ],
          ),
          const Spacer(),
          const Icon(Icons.lock_outline_rounded, color: Colors.white24, size: 18),
        ],
      ),
    );
  }

  Widget _buildHorizontalScrollChips(List<String> options, String? selectedValue, Function(String?) onSelected) {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        itemBuilder: (context, index) {
          bool isSelected = selectedValue == options[index];
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              label: Text(options[index]),
              selected: isSelected,
              onSelected: (selected) => onSelected(selected ? options[index] : null),
              selectedColor: bgOrange,
              backgroundColor: const Color(0xFF20201F),
              labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.white54),
            ),
          );
        },
      ),
    );
  }

  Widget _buildColorChips() {
    return Wrap(
      spacing: 10,
      children: _zoneOptions.map((zone) {
        bool isSelected = _selectedZoneChip == zone['label'];
        return ChoiceChip(
          label: Text(zone['label']),
          selected: isSelected,
          onSelected: (selected) => setState(() => _selectedZoneChip = selected ? zone['label'] : null),
          selectedColor: zone['color'],
          backgroundColor: const Color(0xFF20201F),
        );
      }).toList(),
    );
  }

  Widget _buildManualField(String hint, TextEditingController controller, Function(String) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
          filled: true,
          fillColor: const Color(0xFF20201F),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        ),
      ),
    );
  }
}