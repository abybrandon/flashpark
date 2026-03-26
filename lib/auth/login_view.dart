import 'package:flashpark/auth/register_view.dart'; 
import 'package:flashpark/dashboard/parking_list_page.dart';
import 'package:flashpark/dashboard/vehicle_page.dart';
import 'package:flashpark/navigation/navigation_bar.dart';
import 'package:flashpark/theme.dart';
import 'package:flashpark/model/parking_model.dart'; // Import model buat openBox
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart'; 

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  // FUNGSI LOGIN LOCAL DENGAN HIVE - MULTI USER VERSION
  Future<void> _handleLogin() async {
    // 1. Tutup keyboard agar tidak mengganggu UI
    FocusScope.of(context).unfocus();

    // Validasi input tidak boleh kosong
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Email dan Password tidak boleh kosong")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Ambil database massal (users_box) dan box session (settings_box)
      var usersBox = Hive.box('users_box');
      var sessionBox = Hive.box('settings_box');

      String emailInput = _emailController.text.trim().toLowerCase();

      // 2. Cari data user berdasarkan email (Key unik kita)
      Map? userData = usersBox.get(emailInput);

      // Simulasi delay sedikit biar transisi terasa natural
      await Future.delayed(const Duration(milliseconds: 800));

      if (!mounted) return;

      // Cek apakah data user terdaftar di database kita
      if (userData == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Akun tidak ditemukan. Silakan Register dahulu."),
            backgroundColor: Colors.orange,
          ),
        );
      } 
      // 3. Cek kecocokan password yang diinput dengan yang ada di database user
      else if (_passwordController.text == userData['password']) {
        
        // --- PROSES LOGIN MULTI-USER ---

        // A. SIMPAN SESSION: Catat email dan nama user yang sedang login sekarang
        await sessionBox.put('currentUserEmail', emailInput);
        await sessionBox.put('fullName', userData['fullName']);

        // B. BUKA BOX PARKIR KHUSUS: Memastikan box parkir milik user ini terbuka
        // Kita ganti karakter titik (.) menjadi (_) karena Hive Box name dilarang pake titik
        String userBoxName = 'parking_${emailInput.replaceAll('.', '_')}';
        await Hive.openBox<ParkingModel>(userBoxName);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Welcome back, ${userData['fullName']}!"),
            backgroundColor: const Color(0xFF6B8E6B),
            behavior: SnackBarBehavior.floating,
          ),
        );

        // 4. LOGIKA SKIP PEMILIHAN KENDARAAN (PENTING!)
        // Kita cek field 'jenisKendaraan' langsung dari database user (userData)
        String storedVehicle = userData['jenisKendaraan'] ?? "";

        if (storedVehicle.isEmpty) {
          // Jika data kendaraan MASIH KOSONG, baru disuruh pilih kendaraan
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const VehicleSelectionPage()),
            (route) => false,
          );
        } else {
          // Jika data kendaraan SUDAH ADA, simpan ke session kendaraan aktif 
          // dan langsung skip ke Dashboard utama
          await sessionBox.put('jenisKendaraan', storedVehicle);
          
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const MainNavigation()),
            (route) => false,
          );
        }

      } else {
        // Jika password yang diinput tidak cocok dengan database
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Email atau Password salah!"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Terjadi kesalahan sistem: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: basicColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30.0),
          child: Column(
            children: [
              const SizedBox(height: 20),
              // Menampilkan Logo FlashPark
              Image.asset("images/logoonly.png", height: 140, width: 140),
              const SizedBox(height: 10),
              // Menampilkan Judul Aplikasi dengan Style Khusus
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: "Flash ",
                      style: TextStyle(
                        color: bgOrange,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextSpan(
                      text: "Park",
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              
              // Input Field untuk Email
              _buildInput(
                controller: _emailController,
                label: "Email",
                icon: Icons.alternate_email_rounded,
              ),
              const SizedBox(height: 20),
              
              // Input Field untuk Password
              _buildInput(
                controller: _passwordController,
                label: "Password",
                icon: Icons.lock_outline_rounded,
                isPass: true,
              ),
              const SizedBox(height: 40),

              // Tombol Utama Sign In
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: bgOrange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white, 
                            strokeWidth: 2
                          ),
                        )
                      : const Text(
                          "Sign In",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 30),
              
              // Link navigasi ke halaman pendaftaran (Register)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Don't have an account? ", 
                    style: TextStyle(color: Colors.white38),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context, 
                        MaterialPageRoute(builder: (context) => const RegisterPage())
                      );
                    },
                    child: Text(
                      "Sign Up",
                      style: TextStyle(
                        color: bgOrange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Link Kebijakan Privasi (Hiasan)
              // const Text(
              //   "Privacy Policy",
              //   style: TextStyle(
              //     fontSize: 13,
              //     color: Colors.white,
              //     decoration: TextDecoration.underline,
              //   ),
              // ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // Helper Widget untuk membuat Input Field yang seragam
  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPass = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 20, bottom: 8),
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600, 
              color: Colors.white70
            ),
          ),
        ),
        TextField(
          controller: controller,
          obscureText: isPass,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: "Enter your $label",
            hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
            prefixIcon: Icon(icon, color: Colors.white54, size: 20),
            filled: true,
            fillColor: const Color(0xFF20201F),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 25, 
              vertical: 20
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(50),
              borderSide: const BorderSide(color: Colors.white12, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(50),
              borderSide: const BorderSide(color: Colors.white38, width: 1.5),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(50)
            ),
          ),
        ),
      ],
    );
  }
}