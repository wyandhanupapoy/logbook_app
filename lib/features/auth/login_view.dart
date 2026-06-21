// lib/features/auth/login_view.dart
//
// AUTH REAL (bukan dummy) untuk Modul 5
// -----------------------------------------------------------------------------
// PENTING soal keamanan: role, uid, dan teamId TIDAK PERNAH boleh dipilih
// sendiri oleh pengguna lewat dropdown di halaman ini -- itu akan membuat
// siapa pun bisa "memilih jadi Ketua" tanpa otorisasi. Ketiga nilai itu
// HANYA datang dari hasil query ke collection 'users' di MongoDB Atlas
// (lihat MongoService.findUser()), sesuai data yang sudah diinput manual
// oleh dosen/aslab di Atlas.
//
// Karena modul ini levelnya praktikum (bukan production), password
// disimpan plain-text di MongoDB sesuai keputusan eksplisit kalian
// sebelumnya -- TIDAK ada hashing (bcrypt/argon2) di sini.
//
// Sebelum login bisa berjalan, kamu HARUS:
//   1. Isi file .env (salin dari .env.example) dengan connection string
//      MongoDB Atlas asli kamu.
//   2. Buat collection 'users' di Atlas dan masukkan minimal 1 dokumen,
//      contoh:
//      { "username": "budi", "password": "rahasia123",
//        "role": "Ketua", "teamId": "TIM-A" }

import 'package:flutter/material.dart';
import '../../services/mongo_service.dart';
import '../logbook/log_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String? _errorText;
  bool _isLoading = false;

  Future<void> _handleLogin() async {
    if (_usernameController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      setState(() => _errorText = "Username dan password tidak boleh kosong");
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    try {
      if (!MongoService.isConnected) {
        await MongoService.connect();
      }

      final userDoc = await MongoService.findUser(
        _usernameController.text.trim(),
        _passwordController.text.trim(),
      );

      if (userDoc == null) {
        setState(() {
          _errorText = "Username atau password salah";
          _isLoading = false;
        });
        return;
      }

      final String role = userDoc['role'] ?? 'Anggota';
      final String teamId = userDoc['teamId'] ?? 'no_team';
      final String uid = userDoc['_id'].toString();

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => LogView(
            userId: uid,
            userRole: role,
            teamId: teamId,
          ),
        ),
      );
    } catch (e) {
      // Gagal konek ke MongoDB (internet mati, connection string salah,
      // dsb). Login REAL butuh koneksi karena data user ada di cloud,
      // jadi -- berbeda dengan fitur Logbook yang offline-first -- proses
      // login sendiri TIDAK bisa offline-first.
      setState(() {
        _errorText = "Gagal terhubung ke server: periksa koneksi internet "
            "atau konfigurasi .env (MONGO_URI).\nDetail: $e";
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.menu_book, size: 72, color: Colors.indigo),
                const SizedBox(height: 8),
                const Text(
                  "Logbook Digital",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const Text(
                  "Login terhubung ke MongoDB Atlas",
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _usernameController,
                  decoration: const InputDecoration(
                    labelText: "Username",
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: "Password",
                    prefixIcon: Icon(Icons.lock),
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 8),
                  Text(_errorText!,
                      style: const TextStyle(color: Colors.red, fontSize: 13)),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(14)),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text("Masuk"),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
