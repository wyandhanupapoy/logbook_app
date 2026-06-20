// lib/features/logbook/widgets/log_item_widget.dart
//
// CUSTOM WIDGET (Reusable)
// -----------------------------------------------------------------------------
// CATATAN: File ini TIDAK dituliskan kodenya secara eksplisit di teks modul.
// Modul hanya menyebutkan keberadaannya di diagram struktur folder (3.1) dan
// di Tujuan Pembelajaran ("menerapkan desain UI menggunakan Card dan ListTile").
// Saya buat implementasinya di sini agar folder widgets/ tidak kosong dan
// log_view.dart bisa memecah UI-nya menjadi widget kecil yang reusable,
// sesuai poin "Custom Widgets: Memecah UI menjadi bagian kecil agar Reusable"
// di Materi Esensial.
//
// Liskov Substitution di sini berlaku longgar: widget ini menerima
// LogModel apa pun (asal punya title/description/date) tanpa peduli
// dari mana asalnya.

import 'package:flutter/material.dart';
import '../models/log_model.dart';

class LogItemWidget extends StatelessWidget {
  final LogModel log;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const LogItemWidget({
    super.key,
    required this.log,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      child: ListTile(
        leading: const Icon(Icons.note),
        title: Text(
          log.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(log.description),
        trailing: Wrap(
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
