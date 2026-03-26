import 'package:flashpark/auth/login_view.dart';
import 'package:flutter/material.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:geolocator/geolocator.dart'; // WAJIB IMPORT INI

class OnBoardingScreen extends StatefulWidget {
  const OnBoardingScreen({super.key});

  @override
  State<OnBoardingScreen> createState() => _OnBoardingScreenState();
}

class _OnBoardingScreenState extends State<OnBoardingScreen> {
  final introKey = GlobalKey<IntroductionScreenState>();

  // FUNGSI BARU: Minta Izin Lokasi
  Future<void> _requestLocationPermission(BuildContext context) async {
    LocationPermission permission;

    // Cek status izin saat ini
    permission = await Geolocator.checkPermission();
    
    if (permission == LocationPermission.denied) {
      // Munculkan popup sistem untuk minta izin
      permission = await Geolocator.requestPermission();
      
      if (permission == LocationPermission.denied) {
        // Jika user menolak, kita kasih tahu lewat snackbar (opsional)
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Akses lokasi ditolak, koordinat tidak akan tersimpan.")),
          );
        }
      }
    }

    if (permission == LocationPermission.deniedForever) {
      // Jika user menolak permanen, harus setting manual di HP
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Izin lokasi diblokir permanen. Aktifkan di pengaturan HP.")),
        );
      }
    }
    
    // Setelah urusan izin selesai (apapun hasilnya), baru pindah halaman
    if (context.mounted) {
      _navigateToLogin(context);
    }
  }

  void _navigateToLogin(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Masuk ke Halaman Login")),
    );
  }

  Widget _buildFullScreenImage(String assetName) {
    return Image.asset(
      'images/$assetName',
      fit: BoxFit.cover,
      height: double.infinity,
      width: double.infinity,
      alignment: Alignment.center,
    );
  }

  @override
  Widget build(BuildContext context) {
    const pageDecoration = PageDecoration(
      fullScreen: true,
      bodyFlex: 0,
      imageFlex: 1,
      safeArea: 0,
    );

    return IntroductionScreen(
      key: introKey,
      globalBackgroundColor: const Color(0xFF121212),
      allowImplicitScrolling: true,
      pages: [
        PageViewModel(
          titleWidget: const SizedBox.shrink(),
          bodyWidget: const SizedBox.shrink(),
          image: _buildFullScreenImage('1.png'), 
          decoration: pageDecoration,
        ),
        PageViewModel(
          titleWidget: const SizedBox.shrink(),
          bodyWidget: const SizedBox.shrink(),
          image: _buildFullScreenImage('2.png'),
          decoration: pageDecoration,
        ),
        PageViewModel(
          titleWidget: const SizedBox.shrink(),
          bodyWidget: const SizedBox.shrink(),
          image: _buildFullScreenImage('3.png'),
          decoration: pageDecoration,
        ),
      ],
      
      // MODIFIKASI DISINI: Panggil fungsi request permission
      onDone: () => _requestLocationPermission(context),
      onSkip: () => _requestLocationPermission(context),
      
      showSkipButton: true,
      skipOrBackFlex: 0,
      nextFlex: 0,
      showBackButton: false,
      skip: const Text('Lewati', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
      next: const Icon(Icons.arrow_forward, color: Color(0xFFE2983F ), size: 30),
      done: const Text('Mulai', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFE2983F), fontSize: 16)),
      controlsMargin: const EdgeInsets.only(bottom: 24),
      controlsPadding: const EdgeInsets.all(16),
      dotsDecorator: const DotsDecorator(
        size: Size(10.0, 10.0),
        color: Colors.white54,
        activeSize: Size(22.0, 10.0),
        activeColor: Color(0xFFE2983F),
        activeShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(25.0)),
        ),
      ),
    );
  }
}