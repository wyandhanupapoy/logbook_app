// lib/features/logbook/widgets/log_item_widget.dart
//
// CUSTOM WIDGET (Reusable) - diperbarui untuk Modul 5
// -----------------------------------------------------------------------------
// Perubahan dari Modul 3: onEdit dan onDelete sekarang NULLABLE.
// Ini adalah pola RBAC di level UI: kalau LogView memutuskan user tidak
// punya izin (lewat AccessControlService.canPerform()), ia mengirim null
// sebagai callback, dan IconButton otomatis tampil non-aktif/transparan
// (disabled) -- bukan disembunyikan dengan if/else manual berulang di
// banyak tempat.

import 'package:flutter/material.dart';
import '../models/log_model.dart';

class LogItemWidget extends StatelessWidget {
  final LogModel log;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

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
        leading: Icon(
          log.isPublic ? Icons.public : Icons.lock_outline,
          color: log.isPublic ? Colors.green : Colors.grey,
        ),
        title: Text(
          log.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          log.description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Wrap(
          children: [
            // IconButton dengan onPressed: null otomatis terlihat redup
            // (disabled) oleh Flutter -- ini cara aman menampilkan "tombol
            // ada tapi tidak bisa dipakai" tanpa elemen UI hilang tiba-tiba.
            IconButton(
              icon: const Icon(Icons.edit),
              color: onEdit != null ? Colors.blue : Colors.grey[300],
              onPressed: onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              color: onDelete != null ? Colors.red : Colors.grey[300],
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
