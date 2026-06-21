// lib/features/logbook/log_view.dart
//
// LANGKAH 4: Implementasi UI Reactive + RBAC + Markdown + Connectivity
// -----------------------------------------------------------------------------
// Penyesuaian dari Modul 3:
//   1. LogView sekarang butuh tiga data identitas (userId, role, teamId)
//      dari hasil login -- dikirim lewat constructor, bukan hardcode.
//   2. Tombol edit/delete di setiap item HANYA muncul kalau
//      AccessControlService.canPerform() mengizinkan (RBAC UI-level).
//      Catatan: ini HANYA "menyembunyikan tombol", bukan satu-satunya
//      pertahanan -- LogController tetap melakukan pengecekan ulang
//      sebelum benar-benar mengubah data (defense in depth).
//   3. Deskripsi log ditampilkan sebagai Markdown (flutter_markdown),
//      dan ada toggle Public/Private sesuai Task 5.
//   4. Indikator titik hijau/merah di AppBar menunjukkan status koneksi
//      ke MongoDB Atlas (Online/Offline), sesuai HINTS.

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'log_controller.dart';
import 'models/log_model.dart';
import 'widgets/log_item_widget.dart';
import '../../services/access_control_service.dart';

class LogView extends StatefulWidget {
  final String userId;
  final String userRole;
  final String teamId;

  const LogView({
    super.key,
    required this.userId,
    required this.userRole,
    required this.teamId,
  });

  @override
  State<LogView> createState() => _LogViewState();
}

class _LogViewState extends State<LogView> {
  late final LogController _controller;

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  final ValueNotifier<List<LogModel>> _filteredLogs = ValueNotifier([]);

  @override
  void initState() {
    super.initState();
    _controller = LogController(
      currentUserId: widget.userId,
      currentUserRole: widget.userRole,
      currentTeamId: widget.teamId,
    );
    _controller.logsNotifier.addListener(_syncFilterWithSource);
    _filteredLogs.value = _controller.logsNotifier.value;
  }

  void _syncFilterWithSource() {
    if (_searchController.text.isEmpty) {
      _filteredLogs.value = _controller.logsNotifier.value;
    } else {
      _searchLog(_searchController.text);
    }
  }

  void _searchLog(String query) {
    if (query.isEmpty) {
      _filteredLogs.value = _controller.logsNotifier.value;
    } else {
      _filteredLogs.value = _controller.logsNotifier.value
          .where((log) => log.title.toLowerCase().contains(query.toLowerCase()))
          .toList();
    }
  }

  @override
  void dispose() {
    _controller.logsNotifier.removeListener(_syncFilterWithSource);
    _titleController.dispose();
    _contentController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showAddLogDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Tambah Catatan Baru"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(hintText: "Judul Catatan"),
            ),
            TextField(
              controller: _contentController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: "Isi Deskripsi (mendukung Markdown, mis. **tebal**)",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_titleController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Judul catatan tidak boleh kosong")),
                );
                return;
              }

              final success = await _controller.addLog(
                _titleController.text,
                _contentController.text,
              );

              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Akses ditolak: role kamu tidak boleh menambah catatan"),
                  ),
                );
              }

              _syncFilterWithSource();
              _titleController.clear();
              _contentController.clear();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text("Simpan"),
          ),
        ],
      ),
    );
  }

  void _showEditLogDialog(int index, LogModel log) {
    _titleController.text = log.title;
    _contentController.text = log.description;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Catatan"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _titleController),
            TextField(controller: _contentController, maxLines: 4),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_titleController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Judul catatan tidak boleh kosong")),
                );
                return;
              }

              final success = await _controller.updateLog(
                  index, _titleController.text, _contentController.text);

              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Akses ditolak: hanya pemilik catatan yang bisa mengedit"),
                  ),
                );
              }

              _syncFilterWithSource();
              _titleController.clear();
              _contentController.clear();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  /// Menampilkan isi lengkap log dalam bentuk Markdown yang sudah dirender,
  /// plus tombol toggle Public/Private (Task 5).
  void _showLogDetail(int index, LogModel log) {
    final bool isOwner = log.authorId == widget.userId;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(log.title,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                  ),
                  Chip(
                    label: Text(log.isPublic ? "Public" : "Private"),
                    backgroundColor:
                        log.isPublic ? Colors.green[100] : Colors.grey[300],
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: Markdown(
                  controller: scrollController,
                  data: log.description.isEmpty
                      ? "_Tidak ada deskripsi._"
                      : log.description,
                ),
              ),
              if (isOwner)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    icon: Icon(log.isPublic ? Icons.lock : Icons.public),
                    label: Text(log.isPublic
                        ? "Jadikan Private"
                        : "Bagikan ke Tim (Public)"),
                    onPressed: () async {
                      await _controller.togglePublic(index);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Logbook Digital"),
        centerTitle: true,
        actions: [
          // HINTS: Connectivity Indicator (titik hijau/merah).
          ValueListenableBuilder<bool>(
            valueListenable: _controller.isOnlineNotifier,
            builder: (context, isOnline, child) {
              return Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 12,
                      color: isOnline ? Colors.greenAccent : Colors.redAccent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isOnline ? "Online" : "Offline",
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => _searchLog(value),
              decoration: const InputDecoration(
                labelText: "Cari Catatan...",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: ValueListenableBuilder<List<LogModel>>(
              valueListenable: _filteredLogs,
              builder: (context, currentLogs, child) {
                if (currentLogs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox_outlined, size: 80, color: Colors.grey[400]),
                        const SizedBox(height: 12),
                        Text(
                          _searchController.text.isEmpty
                              ? "Belum ada catatan.\nTekan tombol + untuk menambah."
                              : "Catatan tidak ditemukan.",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: currentLogs.length,
                  itemBuilder: (context, index) {
                    final log = currentLogs[index];
                    final bool isOwner = log.authorId == widget.userId;

                    // RBAC UI-level: tombol edit/delete hanya tampil kalau
                    // canPerform() mengizinkan. Kalau ditolak, callback
                    // diberi null sehingga LogItemWidget tahu untuk
                    // menyembunyikan ikonnya (lihat log_item_widget.dart).
                    final canEdit = AccessControlService.canPerform(
                        widget.userRole, AccessControlService.actionUpdate,
                        isOwner: isOwner);
                    final canDelete = AccessControlService.canPerform(
                        widget.userRole, AccessControlService.actionDelete,
                        isOwner: isOwner);

                    return Dismissible(
                      key: Key(log.id ?? log.date),
                      direction: canDelete
                          ? DismissDirection.endToStart
                          : DismissDirection.none,
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (direction) async {
                        final originalIndex =
                            _controller.logsNotifier.value.indexOf(log);
                        if (originalIndex != -1) {
                          await _controller.removeLog(originalIndex);
                          _syncFilterWithSource();
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Catatan dihapus")),
                          );
                        }
                      },
                      child: GestureDetector(
                        onTap: () {
                          final originalIndex =
                              _controller.logsNotifier.value.indexOf(log);
                          _showLogDetail(originalIndex, log);
                        },
                        child: LogItemWidget(
                          log: log,
                          onEdit: canEdit
                              ? () {
                                  final originalIndex =
                                      _controller.logsNotifier.value.indexOf(log);
                                  _showEditLogDialog(originalIndex, log);
                                }
                              : null,
                          onDelete: canDelete
                              ? () async {
                                  final originalIndex =
                                      _controller.logsNotifier.value.indexOf(log);
                                  if (originalIndex != -1) {
                                    await _controller.removeLog(originalIndex);
                                    _syncFilterWithSource();
                                  }
                                }
                              : null,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: AccessControlService.canPerform(
                widget.userRole, AccessControlService.actionCreate)
            ? _showAddLogDialog
            : null,
        tooltip: "Tambah Catatan",
        backgroundColor: AccessControlService.canPerform(
                widget.userRole, AccessControlService.actionCreate)
            ? null
            : Colors.grey,
        child: const Icon(Icons.add),
      ),
    );
  }
}
