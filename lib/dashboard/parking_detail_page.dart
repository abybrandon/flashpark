import 'dart:io';
import 'package:flashpark/theme.dart';
import 'package:flashpark/model/parking_model.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class ParkingDetailPage extends StatefulWidget {
  final ParkingModel parking;
  const ParkingDetailPage({super.key, required this.parking});

  @override
  State<ParkingDetailPage> createState() => _ParkingDetailPageState();
}

class _ParkingDetailPageState extends State<ParkingDetailPage> {
  late TextEditingController _priceController;
  File? _receiptImage;

  @override
  void initState() {
    super.initState();
    // Ambil data harga lama jika sudah ada
    _priceController = TextEditingController(
      text: widget.parking.price > 0 ? widget.parking.price.toString() : "",
    );
    // Ambil data struk lama jika sudah ada
    if (widget.parking.receiptPath != null) {
      _receiptImage = File(widget.parking.receiptPath!);
    }
  }

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  // --- FUNGSI BARU: Logika Hapus Data Parkir ---
  Future<void> _deleteParkingData() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A19),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Hapus Riwayat?",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          "Data ini akan dihapus permanen dari riwayat parkir kamu.",
          style: TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("BATAL", style: TextStyle(color: Colors.white38)),
          ),
          ElevatedButton(
            onPressed: () async {
              // 1. Hapus file gambar di memori jika bukan data dummy
              if (!widget.parking.photoPath.startsWith('images/')) {
                final file = File(widget.parking.photoPath);
                if (await file.exists()) await file.delete();
              }
              
              // 2. Hapus file struk jika ada
              if (widget.parking.receiptPath != null) {
                final receiptFile = File(widget.parking.receiptPath!);
                if (await receiptFile.exists()) await receiptFile.delete();
              }

              // 3. Hapus dari Hive Database
              await widget.parking.delete();

              if (mounted) {
                Navigator.pop(context); // Tutup Dialog
                Navigator.pop(context); // Kembali ke halaman sebelumnya
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Data parkir berhasil dihapus")),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text(
              "HAPUS",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // --- LOGIKA BARU: Widget Gambar Dinamis untuk menangani Hardcode Admin & Real Data User ---
  Widget _buildDynamicImage(String path, {double? width, double? height, double? borderRadius}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius ?? 0),
      child: path.startsWith('images/')
          ? Image.asset(
              path,
              width: width,
              height: height,
              fit: BoxFit.cover,
            )
          : Image.file(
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
            ),
    );
  }

  // --- UPDATE: Fungsi Buka Google Maps dengan Koordinat Asli Menggunakan Uri.https ---
  Future<void> _launchMaps() async {
    final lat = widget.parking.latitude;
    final lng = widget.parking.longitude;

    if (lat == null || lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Koordinat lokasi tidak tersedia")),
      );
      return;
    }

    // Format link Uri.https yang benar untuk membuka Google Maps ke titik koordinat tertentu
    final Uri googleMapsUrl = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$lat,$lng',
    });

    try {
      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(
          googleMapsUrl,
          mode: LaunchMode.externalApplication, // Membuka aplikasi Google Maps langsung
        );
      } else {
        throw 'Could not launch $googleMapsUrl';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal membuka Maps: $e")),
        );
      }
    }
  }

  void _showReceiptSourceSheet(
    BuildContext context,
    StateSetter setModalState,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A19),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            const ListTile(
              title: Text(
                "Sumber Foto Struk",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.orange),
              title: const Text(
                "Ambil Kamera",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _getReceiptImage(ImageSource.camera, setModalState);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.orange),
              title: const Text(
                "Pilih dari Galeri",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _getReceiptImage(ImageSource.gallery, setModalState);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _getReceiptImage(
    ImageSource source,
    StateSetter setModalState,
  ) async {
    final picker = ImagePicker();
    final photo = await picker.pickImage(source: source, imageQuality: 50);
    if (photo != null) {
      setModalState(() => _receiptImage = File(photo.path));
    }
  }

  void _showAddOrEditPricePopup() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A19),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            widget.parking.price > 0
                ? "Edit Biaya & Struk"
                : "Input Biaya & Struk",
            style: const TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Harga Parkir (Rp)",
                    labelStyle: const TextStyle(color: Colors.white54),
                    prefixText: "Rp ",
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: bgOrange),
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                GestureDetector(
                  onTap: () => _showReceiptSourceSheet(context, setModalState),
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: _receiptImage != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.file(
                              _receiptImage!,
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.receipt_long,
                                color: Colors.white54,
                                size: 40,
                              ),
                              SizedBox(height: 8),
                              Text(
                                "Tambah Foto Struk",
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                if (_receiptImage != null)
                  TextButton.icon(
                    onPressed: () =>
                        _showReceiptSourceSheet(context, setModalState),
                    icon: const Icon(
                      Icons.edit,
                      size: 16,
                      color: Colors.orange,
                    ),
                    label: const Text(
                      "Ganti Foto Struk",
                      style: TextStyle(color: Colors.orange, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "Batal",
                style: TextStyle(color: Colors.white54),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_priceController.text.isNotEmpty) {
                  widget.parking.price = int.parse(_priceController.text);
                  if (_receiptImage != null &&
                      _receiptImage!.path != widget.parking.receiptPath) {
                    final appDir = await getApplicationDocumentsDirectory();
                    final fileName =
                        'receipt_${DateTime.now().millisecondsSinceEpoch}.jpg';
                    final savedReceipt = await _receiptImage!.copy(
                      '${appDir.path}/$fileName',
                    );
                    widget.parking.receiptPath = savedReceipt.path;
                  }
                  await widget.parking.save();
                  if (mounted) Navigator.pop(context);
                  setState(() {});
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: bgOrange),
              child: const Text(
                "Simpan",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: basicColor,
      appBar: AppBar(
        title: const Text("Detail Lokasi Parkir"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        // --- TOMBOL DELETE ---
        actions: [
          IconButton(
            onPressed: _deleteParkingData,
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // GAMBAR LOKASI UTAMA (MENGGUNAKAN LOGIKA DINAMIS)
            _buildDynamicImage(
              widget.parking.photoPath,
              height: 220,
              width: double.infinity,
              borderRadius: 20,
            ),
            const SizedBox(height: 25),

            // Baris Detail Lokasi
            _buildDetailRow(Icons.layers, "Lantai", widget.parking.floor),
            _buildDetailRow(
              Icons.grid_view,
              "Zona / Pilar",
              widget.parking.block,
            ),
            _buildDetailRow(
              Icons.access_time,
              "Waktu Masuk",
              DateFormat(
                'HH:mm - dd MMM yyyy',
              ).format(widget.parking.entryTime),
            ),

            // --- INFO ALAMAT GPS ---
            if (widget.parking.address != null)
              _buildDetailRow(
                Icons.location_on,
                "Alamat GPS",
                widget.parking.address!,
              ),

            // Tampilan Koordinat & Tombol Maps
            if (widget.parking.latitude != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _launchMaps,
                  icon: const Icon(Icons.map, color: Colors.white),
                  label: const Text(
                    "PETUNJUK ARAH (GOOGLE MAPS)",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: bgOrange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (widget.parking.notes != null &&
                widget.parking.notes!.isNotEmpty)
              _buildDetailRow(Icons.notes, "Catatan", widget.parking.notes!),

            const SizedBox(height: 20),
            const Divider(color: Colors.white12),
            const SizedBox(height: 20),

            // Bagian Struk dan Biaya
            Center(
              child: Column(
                children: [
                  if (widget.parking.receiptPath != null) ...[
                    const Text(
                      "BUKTI STRUK PEMBAYARAN",
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 10,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 15),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(widget.parking.receiptPath!),
                        height: 250,
                        width: 200,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  if (widget.parking.price == 0)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _showAddOrEditPricePopup,
                        icon: const Icon(
                          Icons.add_circle_outline,
                          color: Colors.white,
                        ),
                        label: const Text(
                          "MASUKKAN HARGA & STRUK",
                          style: TextStyle(color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: bgOrange,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: _showAddOrEditPricePopup,
                      child: Column(
                        children: [
                          const Text(
                            "Total Biaya Parkir",
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Rp ${NumberFormat('#,###', 'id_ID').format(widget.parking.price)}",
                                style: TextStyle(
                                  color: bgOrange,
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Icon(
                                Icons.edit_note,
                                color: Colors.white38,
                              ),
                            ],
                          ),
                          const Text(
                            "(Klik untuk edit)",
                            style: TextStyle(
                              color: Colors.white24,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        children: [
          Icon(icon, color: Colors.white24, size: 20),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
                Text(
                  value,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}