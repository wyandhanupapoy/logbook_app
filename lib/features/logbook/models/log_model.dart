// lib/features/logbook/models/log_model.dart
//
// LANGKAH 1: Abstraksi Data (Model)
// -----------------------------------------------------------------------------
// Ini adalah "standar data" yang dipakai bersama oleh View dan Controller.
// Prinsip Dependency Inversion (DIP) diterapkan di sini: View TIDAK PERNAH
// mengakses data mentah (Map / JSON) secara langsung. View hanya mengenal
// LogModel. Yang tahu cara mengubah Map jadi LogModel (dan sebaliknya)
// hanya class ini sendiri.

class LogModel {
  final String title;
  final String date;
  final String description;

  LogModel({
    required this.title,
    required this.date,
    required this.description,
  });

  /// Factory constructor: mengonversi Map (hasil decode JSON) menjadi
  /// objek LogModel. Dipakai saat MEMBACA data dari Shared Preferences.
  factory LogModel.fromMap(Map<String, dynamic> map) {
    return LogModel(
      title: map['title'],
      date: map['date'],
      description: map['description'],
    );
  }

  /// Mengonversi objek LogModel menjadi Map agar bisa di-encode ke JSON.
  /// Dipakai saat MENYIMPAN data ke Shared Preferences.
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'date': date,
      'description': description,
    };
  }
}
