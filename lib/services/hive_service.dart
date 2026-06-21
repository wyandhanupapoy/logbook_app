// lib/services/hive_service.dart
//
// LANGKAH 1 & 3: Setup Hive sebagai Cache Lokal (Offline-First)
// -----------------------------------------------------------------------------
// Berbeda dengan SharedPreferences di Modul 3 (yang menyimpan teks JSON),
// Hive menyimpan objek LogModel secara BINER langsung lewat TypeAdapter
// yang digenerate oleh build_runner. Ini jauh lebih cepat untuk data
// berjumlah banyak.
//
// Strategi Offline-First:
//   1. Saat aplikasi dibuka, UI SELALU baca dari Hive (box) lebih dulu,
//      supaya konten langsung tampil tanpa menunggu internet.
//   2. Di belakang layar, kalau ada koneksi, data terbaru dari MongoDB
//      akan disinkronkan ke box ini (lihat LogController.syncWithCloud()).

import 'package:hive_flutter/hive_flutter.dart';
import '../features/logbook/models/log_model.dart';

class HiveService {
  static const String _boxName = 'logs_box';

  /// Dipanggil sekali di main.dart sebelum runApp(). Mendaftarkan
  /// TypeAdapter (hasil generate build_runner) dan membuka box.
  static Future<void> init() async {
    await Hive.initFlutter();

    // LogModelAdapter() berasal dari log_model.g.dart (file generated).
    // Baris ini akan error "LogModelAdapter is not defined" SAMPAI kamu
    // menjalankan build_runner di laptop (lihat instruksi VS Code).
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(LogModelAdapter());
    }

    await Hive.openBox<LogModel>(_boxName);
  }

  static Box<LogModel> get _box => Hive.box<LogModel>(_boxName);

  static List<LogModel> getAllLogs() {
    return _box.values.toList();
  }

  /// Key di Hive box memakai id MongoDB (String) supaya mudah dicocokkan
  /// saat sinkronisasi. Jika id null (belum pernah ke cloud), pakai
  /// timestamp sebagai key sementara.
  static Future<void> saveLog(LogModel log) async {
    final key = log.id ?? DateTime.now().millisecondsSinceEpoch.toString();
    await _box.put(key, log);
  }

  static Future<void> deleteLog(String key) async {
    await _box.delete(key);
  }

  /// Mengosongkan lalu mengisi ulang seluruh box dengan data terbaru dari
  /// cloud. Dipanggil setelah fetchLogsByTeam() berhasil saat online.
  static Future<void> replaceAll(List<LogModel> logs) async {
    await _box.clear();
    for (final log in logs) {
      await saveLog(log);
    }
  }
}
