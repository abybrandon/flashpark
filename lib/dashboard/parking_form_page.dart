import 'dart:io';
import 'package:flashpark/model/parking_model.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class ParkingFormPage extends StatefulWidget {
  const ParkingFormPage({super.key});

  @override
  State<ParkingFormPage> createState() => _ParkingFormPageState();
}

class _ParkingFormPageState extends State<ParkingFormPage> {
  final _floorController = TextEditingController();
  final _blockController = TextEditingController();
  File? _selectedImage;
  bool _isLoading = false;

  // 1. Fungsi Ambil Foto (Sekarang butuh parameter source: Kamera / Galeri)
  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  // 2. Fungsi memunculkan Bottom Sheet (Pilihan dari bawah)
  void _showImageSourceActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)), // Biar sudut atasnya melengkung
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Pilih Sumber Foto',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.orange),
                title: const Text('Ambil dari Galeri'),
                onTap: () {
                  Navigator.pop(context); // Tutup bottom sheet dulu
                  _pickImage(ImageSource.gallery); // Lalu buka galeri
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.orange),
                title: const Text('Ambil dari Kamera'),
                onTap: () {
                  Navigator.pop(context); // Tutup bottom sheet dulu
                  _pickImage(ImageSource.camera); // Lalu buka kamera
                },
              ),
              const SizedBox(height: 10), // Jarak aman di bagian bawah
            ],
          ),
        );
      },
    );
  }

  // 3. Fungsi Simpan ke Hive
  Future<void> _saveParking() async {
    if (_floorController.text.isEmpty || _selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Foto dan Lantai wajib diisi!")),
      );
      return;
    }

    setState(() => _isLoading = true);

    final appDir = await getApplicationDocumentsDirectory();
    final fileName = 'parkir_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final savedImage = await _selectedImage!.copy('${appDir.path}/$fileName');

    final box = Hive.box<ParkingModel>('parking_box');
    
    final newParking = ParkingModel(
      floor: _floorController.text,
      block: _blockController.text,
      photoPath: savedImage.path,
      entryTime: DateTime.now(), vehicleType: ''
    );

    await box.add(newParking);

    setState(() => _isLoading = false);

    if (mounted) {
      Navigator.pop(context); // Kembali ke list
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Form Parkir Baru")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Area Foto (Sekarang kalau diklik manggil Bottom Sheet)
            GestureDetector(
              onTap: () => _showImageSourceActionSheet(context),
              child: Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: _selectedImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(_selectedImage!, fit: BoxFit.cover),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.add_a_photo, size: 50, color: Colors.grey),
                          SizedBox(height: 8),
                          Text("Ketuk untuk tambah foto"),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _floorController,
              decoration: const InputDecoration(
                labelText: "Lantai (Misal: P3)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _blockController,
              decoration: const InputDecoration(
                labelText: "Blok (Misal: B-12)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveParking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  )
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("SIMPAN LOKASI", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}