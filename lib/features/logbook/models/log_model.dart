// lib/features/logbook/models/log_model.dart
//
// LANGKAH 1 (Modul 5): Setup Hive & Abstraksi Data Offline
// -----------------------------------------------------------------------------
// LogModel sekarang punya DUA peran sekaligus:
//   1. Sebagai objek yang disimpan Hive secara BINER di memori HP
//      (lewat anotasi @HiveType / @HiveField + TypeAdapter yang digenerate
//      otomatis oleh build_runner).
//   2. Sebagai objek yang dikonversi ke/dari Map saat berbicara dengan
//      MongoDB Atlas (lewat toMap() / fromMap()), memakai ObjectId dari
//      package mongo_dart.
//
// PENTING: file log_model.g.dart (TypeAdapter) TIDAK ditulis manual di sini.
// File itu WAJIB digenerate oleh build_runner di laptop kamu sendiri dengan:
//   flutter pub run build_runner build --delete-conflicting-outputs
// Menulis file .g.dart secara manual sangat rawan salah (precise byte
// offset/field index), jadi kita serahkan ke generator resminya.
//
// Field authorId & teamId ditambahkan sesuai FR-03 (Role-Based Access) dan
// FR-04 (Team Isolation) di modul. isPublic ditambahkan untuk Task 5
// (Data Privacy & Sovereignty) -- defaultnya false (Private by default).

import 'package:hive/hive.dart';
import 'package:mongo_dart/mongo_dart.dart' show ObjectId;

part 'log_model.g.dart';

@HiveType(typeId: 0)
class LogModel {
  @HiveField(0)
  final String? id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final String description;

  @HiveField(3)
  final String date;

  @HiveField(4)
  final String authorId; // Pemilik asli catatan (untuk RBAC ownership check)

  @HiveField(5)
  final String teamId; // Identitas kelompok (untuk Team Isolation)

  @HiveField(6)
  final bool isPublic; // Task 5: Private by default, true jika dibagikan ke tim

  LogModel({
    this.id,
    required this.title,
    required this.description,
    required this.date,
    required this.authorId,
    required this.teamId,
    this.isPublic = false,
  });

  /// Konversi ke Map untuk dikirim/disimpan ke MongoDB Atlas.
  /// _id memakai ObjectId asli MongoDB, bukan String biasa.
  Map<String, dynamic> toMap() => {
        '_id': id != null ? ObjectId.fromHexString(id!) : ObjectId(),
        'title': title,
        'description': description,
        'date': date,
        'authorId': authorId,
        'teamId': teamId,
        'isPublic': isPublic,
      };

  /// Konversi dari Map (hasil query MongoDB) menjadi LogModel.
  /// Setiap field punya fallback (??) agar tidak crash kalau dokumen lama
  /// di database belum punya field baru (misalnya isPublic ditambahkan
  /// belakangan setelah ada data lama).
  factory LogModel.fromMap(Map<String, dynamic> map) {
    return LogModel(
      id: (map['_id'] as ObjectId?)?.oid,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      date: map['date'] ?? '',
      authorId: map['authorId'] ?? 'unknown_user',
      teamId: map['teamId'] ?? 'no_team',
      isPublic: map['isPublic'] ?? false,
    );
  }
}
