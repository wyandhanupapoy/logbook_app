// lib/services/mongo_service.dart
//
// LANGKAH 3 (bagian Cloud): Koneksi & Operasi MongoDB Atlas
// -----------------------------------------------------------------------------
// Service ini adalah satu-satunya tempat di seluruh aplikasi yang boleh
// "berbicara" langsung dengan MongoDB. LogController dan LoginController
// tidak pernah memanggil mongo_dart secara langsung -- mereka hanya
// memanggil method-method di sini.
//
// Connection string TIDAK pernah ditulis di kode ini. Ia dibaca dari
// file .env (lihat .env.example) lewat flutter_dotenv, supaya kredensial
// MongoDB Atlas milikmu tidak pernah ter-commit ke Git / terlihat di kode.

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:mongo_dart/mongo_dart.dart';
import '../features/logbook/models/log_model.dart';

class MongoService {
  static Db? _db;
  static DbCollection? _logsCollection;
  static DbCollection? _usersCollection;

  static bool get isConnected => _db != null && _db!.isConnected;

  /// Membuka koneksi ke MongoDB Atlas. Dipanggil sekali saat aplikasi
  /// dimulai (lihat main.dart). Jika koneksi gagal (misalnya tidak ada
  /// internet), exception akan dilempar ke pemanggil supaya bisa ditangani
  /// dengan fallback ke mode offline (Hive saja).
  static Future<void> connect() async {
    final uri = dotenv.env['MONGO_URI'];
    final dbName = dotenv.env['MONGO_DB_NAME'] ?? 'logbook_db';

    if (uri == null || uri.isEmpty) {
      throw Exception(
        'MONGO_URI belum diisi di file .env. Salin .env.example ke .env '
        'lalu isi connection string MongoDB Atlas kamu.',
      );
    }

    final parsedUri = Uri.parse(uri);
    final effectiveUri = parsedUri.path == '/' || parsedUri.path.isEmpty
      ? parsedUri.replace(path: '/$dbName').toString()
      : uri;

    _db = await Db.create(effectiveUri);
    await _db!.open();
    _logsCollection = _db!.collection('logs');
    _usersCollection = _db!.collection('users');
  }

  static Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  // ---------------------------------------------------------------------
  // LOGS: operasi CRUD utama untuk koleksi 'logs'
  // ---------------------------------------------------------------------

  /// Mengambil semua log milik [teamId] saja (Team Isolation - FR-04).
  /// Query memfilter di level database, bukan di Flutter, supaya data
  /// tim lain tidak pernah ikut terkirim ke device.
  static Future<List<LogModel>> fetchLogsByTeam(String teamId) async {
    if (_logsCollection == null) return [];
    final results = await _logsCollection!
        .find(where.eq('teamId', teamId))
        .toList();
    return results.map((doc) => LogModel.fromMap(doc)).toList();
  }

  static Future<void> insertLog(LogModel log) async {
    await _logsCollection?.insertOne(log.toMap());
  }

  static Future<void> updateLog(LogModel log) async {
    if (log.id == null) return;
    await _logsCollection?.replaceOne(
      where.eq('_id', ObjectId.fromHexString(log.id!)),
      log.toMap(),
    );
  }

  static Future<void> deleteLog(String id) async {
    await _logsCollection?.deleteOne(where.eq('_id', ObjectId.fromHexString(id)));
  }

  // ---------------------------------------------------------------------
  // USERS: query login (Auth real, bukan dummy)
  // ---------------------------------------------------------------------

  /// Mencari satu dokumen user berdasarkan username & password (plain-text,
  /// sesuai keputusan level modul ini). Mengembalikan null kalau tidak
  /// ketemu / kredensial salah.
  ///
  /// Contoh dokumen yang harus ada di collection 'users' pada Atlas
  /// (diinput manual lewat MongoDB Compass / Atlas UI):
  /// {
  ///   "username": "budi",
  ///   "password": "rahasia123",
  ///   "role": "Ketua",
  ///   "teamId": "TIM-A"
  /// }
  static Future<Map<String, dynamic>?> findUser(
      String username, String password) async {
    if (_usersCollection == null) return null;
    return await _usersCollection!.findOne(
      where.eq('username', username).eq('password', password),
    );
  }
}
