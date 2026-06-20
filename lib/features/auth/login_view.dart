// lib/features/auth/login_view.dart
//
// CATATAN PENTING:
// File ini BUKAN bagian dari teks Modul 3. Ini rekonstruksi sederhana dari
// narasi pembuka Modul 3 ("Anda telah berhasil mengamankan aplikasi") yang
// mengasumsikan kalian sudah punya sistem login dari Modul 2. Karena source
// code Modul 1-2 yang asli tidak tersedia, ini HANYA login dummy (validasi
// lokal sederhana, tanpa backend/API sungguhan) sekadar agar alur aplikasi
// terasa lengkap. Kalau Modul 2 asli kalian berbeda, ganti file ini dengan
// punya kalian sendiri tanpa mengubah apa pun di folder features/logbook/.

import 'package:flutter/material.dart';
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

  void _handleLogin() {
    // Validasi dummy: username & password hanya perlu tidak kosong.
    // Tidak ada pengecekan kredensial sungguhan di sini.
    if (_usernameController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      setState(() {
        _errorText = "Username dan password tidak boleh kosong";
      });
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LogView()),
    );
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
                  Text(_errorText!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _handleLogin,
                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(14)),
                    child: const Text("Masuk"),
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
