# Logbook Digital — Modul 5 (Offline-First & Collaborative Intelligence)

## ⚠️ Yang HARUS kamu lakukan sebelum `flutter run`

### 1. Setup file `.env`
```bash
cp .env.example .env
```
Buka `.env` dan isi `MONGO_URI` dengan connection string MongoDB Atlas kamu sendiri:
```
MONGO_URI=mongodb+srv://<username>:<password>@cluster0.xxxxx.mongodb.net/?retryWrites=true&w=majority
MONGO_DB_NAME=logbook_db
APP_ROLES=Ketua,Anggota
```
**Jangan pernah commit file `.env` ke Git** (sudah ada di `.gitignore`).

### 2. Buat collection `users` di MongoDB Atlas
Lewat Atlas UI atau MongoDB Compass, buat database `logbook_db` (atau sesuai `MONGO_DB_NAME` di `.env`), lalu collection `users`. Masukkan minimal 2 dokumen untuk testing RBAC, contoh:

```json
{
  "username": "budi",
  "password": "rahasia123",
  "role": "Ketua",
  "teamId": "TIM-A"
}
```
```json
{
  "username": "ani",
  "password": "rahasia456",
  "role": "Anggota",
  "teamId": "TIM-A"
}
```

> Catatan: password disimpan plain-text sesuai keputusan level modul ini
> (bukan production-grade). Jangan pakai password asli/sensitif untuk testing.

Collection `logs` akan otomatis terbuat sendiri saat aplikasi pertama kali insert data (tidak perlu dibuat manual).

### 3. Generate file Hive TypeAdapter (`log_model.g.dart`)
File ini **TIDAK** disertakan di paket kode — harus digenerate sendiri:
```bash
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```
Setelah ini berhasil, akan muncul file baru `lib/features/logbook/models/log_model.g.dart`.

### 4. Jalankan seperti biasa
```bash
flutter run
```

---

## Struktur Project
```
lib/
├── main.dart
├── services/
│   ├── access_control_service.dart   (RBAC / Gatekeeper)
│   ├── hive_service.dart             (cache lokal offline-first)
│   └── mongo_service.dart            (koneksi & CRUD MongoDB Atlas)
└── features/
    ├── auth/
    │   └── login_view.dart           (login real ke collection 'users')
    └── logbook/
        ├── log_controller.dart
        ├── log_view.dart
        ├── models/
        │   └── log_model.dart        (@HiveType, perlu build_runner)
        └── widgets/
            └── log_item_widget.dart
```

## Fitur yang sudah diimplementasikan
- [x] Hive sebagai cache lokal (offline-first)
- [x] Sinkronisasi otomatis ke MongoDB Atlas saat online
- [x] Indikator status koneksi (Online/Offline) di AppBar
- [x] RBAC: role 'Ketua' & 'Anggota' dengan hak berbeda
- [x] Ownership check: edit/delete hanya bisa oleh pemilik data (Task 5)
- [x] Toggle Public/Private per catatan
- [x] Markdown rendering untuk isi catatan
- [x] Search real-time, Empty State, Dismissible swipe-to-delete (carry-over dari Modul 3)

## Yang belum/tidak diimplementasikan (jujur, baca sebelum klaim selesai)
- [ ] Hashing password (masih plain-text, sesuai keputusan eksplisit level modul)
- [ ] Conflict resolution kalau dua device edit data yang sama saat offline bersamaan
- [ ] Verifikasi `flutter run` sungguhan di emulator/device — **belum pernah dijalankan oleh AI**, sandbox AI tidak memiliki Flutter SDK maupun emulator
