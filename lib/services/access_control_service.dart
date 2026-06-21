// lib/services/access_control_service.dart
//
// LANGKAH 2: Konstruksi Gatekeeper & Security Policy
// -----------------------------------------------------------------------------
// Ini adalah "Policy Manager" terpusat sesuai prinsip Open-Closed:
// kalau besok ada peran baru atau aturan baru, kita cukup menambah baris
// di _rolePermissions, BUKAN mengubah UI yang sudah ada di banyak tempat.
//
// Catatan penting soal Task 5 (Data Privacy & Sovereignty):
// Modul meminta agar untuk kasus Private/Public log, hak edit/hapus HANYA
// berdasarkan ownership (isOwner), bukan role. Artinya 'Ketua' TIDAK
// otomatis bisa edit/hapus catatan anggota lain hanya karena jabatannya.
// canPerform() di bawah sudah menerapkan ini: untuk action update/delete,
// 'Ketua' juga diuji lewat isOwner sebagaimana 'Anggota' -- bedanya, 'Ketua'
// tetap punya privilese CRUD penuh atas datanya sendiri.

import 'package:flutter_dotenv/flutter_dotenv.dart';

class AccessControlService {
  // Daftar role yang tersedia diambil dari .env supaya mudah dikonfigurasi
  // tanpa mengubah kode (misalnya menambah role 'Asisten' di masa depan).
  static List<String> get availableRoles =>
      dotenv.env['APP_ROLES']?.split(',') ?? ['Anggota'];

  static const String actionCreate = 'create';
  static const String actionRead = 'read';
  static const String actionUpdate = 'update';
  static const String actionDelete = 'delete';

  // Matrix perizinan dasar per role (sebelum aturan ownership diterapkan).
  static final Map<String, List<String>> _rolePermissions = {
    'Ketua': [actionCreate, actionRead, actionUpdate, actionDelete],
    'Anggota': [actionCreate, actionRead],
  };

  /// Mengecek apakah [role] boleh melakukan [action].
  ///
  /// [isOwner] menandakan apakah user yang sedang login adalah pemilik asli
  /// data yang sedang diakses (log.authorId == currentUser.uid).
  ///
  /// Aturan kepemilikan (Task 5 - Sovereignty):
  /// untuk update/delete, SEMUA role (termasuk Ketua) harus isOwner == true.
  /// Ini sengaja lebih strict daripada Langkah 2 di modul (yang masih
  /// memberi Ketua privilese penuh tanpa cek ownership), karena Task 5
  /// secara eksplisit meminta hak edit/hapus berbasis Owner, bukan Role.
  static bool canPerform(String role, String action, {bool isOwner = false}) {
    final permissions = _rolePermissions[role] ?? [];
    final bool hasBasicPermission = permissions.contains(action);

    if (action == actionUpdate || action == actionDelete) {
      // Sesuai Task 5: kedaulatan penuh ada di tangan pemilik data,
      // bukan jabatan/role.
      return hasBasicPermission && isOwner;
    }

    return hasBasicPermission;
  }

  /// Helper khusus untuk visibilitas log sesuai Task 5:
  /// log tampil jika (a) saya pemiliknya, ATAU (b) log itu berstatus Public.
  static bool canView({
    required String currentUserId,
    required String authorId,
    required bool isPublic,
  }) {
    return currentUserId == authorId || isPublic;
  }
}
