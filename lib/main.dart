// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'features/auth/login_view.dart';
import 'services/hive_service.dart';

void main() async {
  // WidgetsFlutterBinding harus diinisialisasi lebih dulu karena kita
  // memanggil kode async (dotenv, Hive) SEBELUM runApp().
  WidgetsFlutterBinding.ensureInitialized();

  // Memuat file .env (connection string MongoDB, dll). Kalau file .env
  // belum ada/belum diisi, aplikasi tetap jalan tapi fitur cloud (login,
  // sinkronisasi) akan gagal dengan pesan error yang jelas, bukan crash
  // diam-diam.
  await dotenv.load(fileName: ".env");

  // Setup Hive (cache lokal offline-first) sebelum UI pertama dirender.
  await HiveService.init();

  runApp(const LogbookApp());
}

class LogbookApp extends StatelessWidget {
  const LogbookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Logbook Digital',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
      ),
      home: const LoginView(),
    );
  }
}
