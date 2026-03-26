import 'package:flashpark/theme.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart'; 

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  _RegisterPageState createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  
  bool _isLoading = false;

  // 1. FUNGSI VALIDASI FORMAT EMAIL
  bool _isEmailValid(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  // 2. FUNGSI REGISTER LOCAL - MULTI USER VERSION
  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();

    // Validasi: Pastikan semua form diisi
    if (_fullNameController.text.isEmpty || 
        _emailController.text.isEmpty || 
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tolong isi semua formnya")),
      );
      return;
    }

    // VALIDASI FORMAT EMAIL
    if (!_isEmailValid(_emailController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Format email tidak valid! Contoh: user@email.com"),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Validasi Panjang Password
    if (_passwordController.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Password minimal 6 karakter!")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // PENTING: Gunakan 'users_box' untuk menyimpan database banyak akun
      var usersBox = Hive.box('users_box');
      String emailKey = _emailController.text.trim().toLowerCase();

      // Cek apakah email sudah terdaftar di database massal
      if (usersBox.containsKey(emailKey)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Email ini sudah terdaftar! Silakan Login."),
            backgroundColor: Colors.orange,
          ),
        );
        setState(() => _isLoading = false);
        return;
      }

      // Simpan data dalam bentuk Map per user
      Map<String, dynamic> userData = {
        'fullName': _fullNameController.text,
        'email': emailKey,
        'password': _passwordController.text,
        'jenisKendaraan': "", // Masih kosong
        'platNomor': "",      // Masih kosong
      };

      // Simpan ke Hive dengan Key berupa Email agar tidak ketimpa user lain
      await usersBox.put(emailKey, userData);

      await Future.delayed(const Duration(seconds: 1));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Pendaftaran Berhasil! Silakan log masuk."),
            backgroundColor: Color(0xFF6B8E6B),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context); 
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Ralat: $e")),
      );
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
              Image.asset("images/logoonly.png", height: 140, width: 140),
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: "Flash ",
                      style: TextStyle(color: bgOrange, fontSize: 26, fontWeight: FontWeight.bold),
                    ),
                    TextSpan(
                      text: "Park",
                      style: const TextStyle(color: Colors.white38, fontSize: 26, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              _buildInput(
                controller: _fullNameController,
                label: "Nama Lengkap",
                icon: Icons.person,
              ),
              const SizedBox(height: 20),
              _buildInput(
                controller: _emailController, 
                label: "Email",
                icon: Icons.email_outlined,
              ),
              const SizedBox(height: 20),
              _buildInput(
                controller: _passwordController,
                label: "Password",
                icon: Icons.lock_outline_rounded,
                isPass: true,
              ),
              const SizedBox(height: 40),
              
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleRegister,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: bgOrange,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          "Daftar",
                          style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Sudah punya akun? ", style: TextStyle(color: Colors.grey)),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Text(
                      "Log Masuk",
                      style: TextStyle(color: bgOrange, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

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
            style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white70),
          ),
        ),
        TextField(
          controller: controller,
          obscureText: isPass,
          keyboardType: label.toLowerCase() == "email" 
              ? TextInputType.emailAddress 
              : TextInputType.text,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: "Masukkan $label anda",
            hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
            prefixIcon: Icon(icon, color: Colors.white54, size: 20),
            filled: true,
            fillColor: const Color(0xFF20201F),
            contentPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(50),
              borderSide: const BorderSide(color: Colors.white12, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(50),
              borderSide: const BorderSide(color: Colors.white38, width: 1.5),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(50)),
          ),
        ),
      ],
    );
  }
}