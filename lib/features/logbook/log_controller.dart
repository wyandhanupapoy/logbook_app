// lib/features/logbook/log_controller.dart
//
// LANGKAH 2: Update Controller (Reactive & Persistent)
// -----------------------------------------------------------------------------
// Controller adalah "Modul Tinggi" (high-level module) sesuai Dependency
// Inversion Principle: ia mengelola LIST OF MODEL, bukan String/Map mentah.
//
// Reaktivitas:
//   logsNotifier adalah ValueNotifier<List<LogModel>>. Setiap kali nilainya
//   diganti (logsNotifier.value = ...), semua widget yang "mendengarkan"
//   lewat ValueListenableBuilder akan otomatis rebuild TANPA setState manual.
//
// Persistensi:
//   Setiap kali data berubah (add/update/remove), kita langsung memanggil
//   saveToDisk() supaya data tidak hilang saat aplikasi ditutup/restart.

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/log_model.dart';

class LogController {
  /// Sumber data utama yang reaktif. UI akan "subscribe" ke notifier ini.
  final ValueNotifier<List<LogModel>> logsNotifier = ValueNotifier([]);

  /// Key yang dipakai untuk menyimpan data di Shared Preferences.
  static const String _storageKey = 'user_logs_data';

  /// Saat Controller pertama kali dibuat, langsung coba muat data lama
  /// dari penyimpanan lokal (kalau ada).
  LogController() {
    loadFromDisk();
  }

  /// CREATE: menambahkan catatan baru ke daftar.
  void addLog(String title, String desc) {
    final newLog = LogModel(
      title: title,
      description: desc,
      date: DateTime.now().toString(),
    );
    // Membuat List baru (spread operator ...) agar ValueNotifier mendeteksi
    // perubahan referensi dan memicu listener.
    logsNotifier.value = [...logsNotifier.value, newLog];
    saveToDisk();
  }

  /// UPDATE: mengganti data pada index tertentu dengan data baru.
  void updateLog(int index, String title, String desc) {
    final currentLogs = List<LogModel>.from(logsNotifier.value);
    currentLogs[index] = LogModel(
      title: title,
      description: desc,
      date: DateTime.now().toString(),
    );
    logsNotifier.value = currentLogs;
    saveToDisk();
  }

  /// DELETE: menghapus catatan berdasarkan index.
  void removeLog(int index) {
    final currentLogs = List<LogModel>.from(logsNotifier.value);
    currentLogs.removeAt(index);
    logsNotifier.value = currentLogs;
    saveToDisk();
  }

  /// Serialization: List<LogModel> -> JSON String -> disimpan di disk.
  Future<void> saveToDisk() async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedData =
        jsonEncode(logsNotifier.value.map((e) => e.toMap()).toList());
    await prefs.setString(_storageKey, encodedData);
  }

  /// Deserialization: JSON String dari disk -> List<LogModel> -> ditampilkan.
  Future<void> loadFromDisk() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_storageKey);
    if (data != null) {
      final List decoded = jsonDecode(data);
      logsNotifier.value = decoded.map((e) => LogModel.fromMap(e)).toList();
    }
  }
}
