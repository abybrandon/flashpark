import 'package:flashpark/model/parking_model.dart';
import 'package:flashpark/onboarding/onboarding_screen.dart';
import 'package:flashpark/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  // 1. Registrasi Adapter
  Hive.registerAdapter(ParkingModelAdapter());

  // 2. Buka Box Master (Wajib untuk Multi-User)
  await Hive.openBox('settings_box');
  await Hive.openBox('users_box');

  // 3. JALANKAN FUNGSI HARDCODE DATA (Seed Data untuk Google Review)
  await seedAdminData();

  runApp(const MyApp());
}

/// FUNGSI KHUSUS UNTUK MENYIAPKAN AKUN PENGETESAN GOOGLE
Future<void> seedAdminData() async {
  var usersBox = Hive.box('users_box');
  String adminEmail = 'admin@gmail.com';

  // Cek apakah akun admin sudah ada agar tidak duplikat saat restart app
  if (!usersBox.containsKey(adminEmail)) {
    // A. BUAT USER ADMIN
    Map<String, dynamic> adminData = {
      'fullName': 'Admin Google Review',
      'email': adminEmail,
      'password': 'admin123',
      'jenisKendaraan': 'Mobil',
      'platNomor': 'B 1234 TEST',
    };
    await usersBox.put(adminEmail, adminData);

    // B. BUKA BOX PARKIR KHUSUS ADMIN (Sesuai Naming Convention Kita)
    String adminBoxName = 'parking_admin@gmail_com';
    var adminParkingBox = await Hive.openBox<ParkingModel>(adminBoxName);

    // C. SUNTIK 7 DATA RIWAYAT PARKIR (Hardcode)
    if (adminParkingBox.isEmpty) {
      List<Map<String, dynamic>> dummyHistories = [
        {
          'floor': 'B1',
          'zone': 'Merah',
          'pillar': 'P-09',
          'price': 5000,
          'addr': 'Grand Indonesia, Jakarta',
          'lat': -6.1951,
          'lng': 106.8230
        },
        {
          'floor': 'B2',
          'zone': 'Hijau',
          'pillar': 'A-12',
          'price': 8500,
          'addr': 'Senayan City, Jakarta Selatan',
          'lat': -6.2273,
          'lng': 106.7974
        },
        {
          'floor': 'P1',
          'zone': 'Biru',
          'pillar': 'B-05',
          'price': 3000,
          'addr': 'Mall Kelapa Gading, Jakarta Utara',
          'lat': -6.1578,
          'lng': 106.9088
        },
        {
          'floor': 'B3',
          'zone': 'Kuning',
          'pillar': 'C-22',
          'price': 12000,
          'addr': 'Central Park Mall, Jakarta Barat',
          'lat': -6.1774,
          'lng': 106.7907
        },
        {
          'floor': 'Lantai Dasar',
          'zone': 'Hijau',
          'pillar': 'D-01',
          'price': 2000,
          'addr': 'Pasar Baru, Jakarta Pusat',
          'lat': -6.1666,
          'lng': 106.8329
        },
        {
          'floor': 'B1',
          'zone': 'Merah',
          'pillar': 'F-15',
          'price': 6000,
          'addr': 'Lotte Shopping Avenue, Jakarta',
          'lat': -6.2241,
          'lng': 106.8248
        },
        {
          'floor': 'P2',
          'zone': 'Biru',
          'pillar': 'G-30',
          'price': 4000,
          'addr': 'Gandaria City, Jakarta Selatan',
          'lat': -6.2442,
          'lng': 106.7836
        },
      ];

      for (int i = 0; i < dummyHistories.length; i++) {
        var data = dummyHistories[i];
        final hardcodedItem = ParkingModel(
          floor: data['floor'],
          block: "Zona: ${data['zone']} | Pilar: ${data['pillar']}",
          photoPath: "images/parkir${i + 1}.png", // Gambar parkir1.png - parkir7.png
          entryTime: DateTime.now().subtract(Duration(days: i + 1, hours: 2)),
          isFinished: true, // Masuk ke Riwayat
          price: data['price'],
          vehicleType: "Mobil",
          address: data['addr'],
          latitude: data['lat'],
          longitude: data['lng'],
        );
        await adminParkingBox.add(hardcodedItem);
      }
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          title: 'Flash Park',
          debugShowCheckedModeBanner: false,
          theme: Config.getTheme(),
          home: const OnBoardingScreen(),
        );
      },
    );
  }
}