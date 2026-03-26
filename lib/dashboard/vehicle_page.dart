import 'package:flashpark/navigation/navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flashpark/theme.dart'; 

class VehicleSelectionPage extends StatefulWidget {
  const VehicleSelectionPage({super.key});

  @override
  State<VehicleSelectionPage> createState() => _VehicleSelectionPageState();
}

class _VehicleSelectionPageState extends State<VehicleSelectionPage> {
  String? _selectedVehicle; 
  final Box _sessionBox = Hive.box('settings_box');
  final Box _usersBox = Hive.box('users_box');

  // Fungsi simpan pilihan ke Hive
  Future<void> _saveVehicleSelection(String type) async {
    setState(() => _selectedVehicle = type);

    // 1. Ambil email user yang sedang login
    String userEmail = _sessionBox.get('currentUserEmail', defaultValue: '');

    if (userEmail.isNotEmpty) {
      // 2. Ambil data user lama, update jenisKendaraannya, lalu simpan balik ke users_box
      Map? userData = _usersBox.get(userEmail);
      if (userData != null) {
        userData['jenisKendaraan'] = type;
        await _usersBox.put(userEmail, userData);
      }
    }

    // 3. Simpan juga ke session biar Dashboard langsung update tanpa refresh
    await _sessionBox.put('jenisKendaraan', type);

    // Feedback visual cepat
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Kendaraan $type dipilih"),
        duration: const Duration(seconds: 1),
        backgroundColor: bgOrange,
        behavior: SnackBarBehavior.floating,
      ),
    );

    // 4. Delay sedikit untuk transisi animasi
    await Future.delayed(const Duration(milliseconds: 600));
    
    if (mounted) {
      // 5. LEMPAR KE MAIN NAVIGATION
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainNavigation()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: basicColor, 
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset("images/logoonly.png", height: 80),
              const SizedBox(height: 20),
              const Text(
                "Pilih Kendaraan Anda",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 40),
              Row(
                children: [
                  Expanded(
                    child: _buildVehicleCard(
                      label: "MOBIL",
                      subLabel: "RODA EMPAT",
                      icon: Icons.directions_car_filled_rounded,
                      type: "Mobil",
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: _buildVehicleCard(
                      label: "MOTOR",
                      subLabel: "RODA DUA",
                      icon: Icons.pedal_bike_rounded, 
                      type: "Motor",
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVehicleCard({
    required String label,
    required String subLabel,
    required IconData icon,
    required String type,
  }) {
    bool isSelected = _selectedVehicle == type;

    return GestureDetector(
      onTap: () => _saveVehicleSelection(type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 30),
        decoration: BoxDecoration(
          color: const Color(0xFF20201F), 
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: isSelected ? bgOrange : Colors.white12,
            width: isSelected ? 3 : 1,
          ),
          boxShadow: isSelected ? [
            BoxShadow(
              color: bgOrange.withOpacity(0.3),
              blurRadius: 15,
              offset: const Offset(0, 5),
            )
          ] : [],
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 50,
              color: isSelected ? bgOrange : Colors.white,
            ),
            const SizedBox(height: 15),
            Text(
              label,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isSelected ? bgOrange : Colors.white,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subLabel,
              style: const TextStyle(
                fontSize: 10,
                color: Colors.white38,
              ),
            ),
          ],
        ),
      ),
    );
  }
}