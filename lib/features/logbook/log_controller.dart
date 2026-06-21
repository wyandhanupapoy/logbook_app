// lib/features/logbook/log_controller.dart
//
// LANGKAH 3 & 4: Implementasi Logika Offline-First & RBAC di Controller
// -----------------------------------------------------------------------------
// Pola "Offline-First" yang dipakai di sini:
//   1. UI selalu baca dari Hive (lokal) dulu lewat logsNotifier -- App
//      tidak pernah menunggu jaringan untuk MENAMPILKAN data.
//   2. Setiap perubahan (add/update/delete) ditulis ke Hive SEGERA (supaya
//      terasa instan), baru kemudian dicoba dikirim ke MongoDB di
//      belakang layar kalau ada koneksi internet.
//   3. syncWithCloud() dipanggil saat aplikasi dibuka untuk menarik data
//      terbaru dari tim (Team Isolation - FR-04) dan menimpa cache lokal.
//
// RBAC (Role-Based Access Control):
//   Controller TIDAK mengecek role secara langsung dengan if/else berulang.
//   Semua keputusan "boleh/tidak boleh" didelegasikan ke
//   AccessControlService.canPerform(), supaya kalau aturan berubah, hanya
//   satu file itu yang perlu diedit (Open-Closed Principle).

import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'models/log_model.dart';
import '../../services/hive_service.dart';
import '../../services/mongo_service.dart';
import '../../services/access_control_service.dart';

class LogController {
  final ValueNotifier<List<LogModel>> logsNotifier = ValueNotifier([]);

  /// Status koneksi terakhir yang diketahui, ditampilkan di UI sebagai
  /// indikator "Online" / "Offline" (lihat HINTS - Connectivity Indicator).
  final ValueNotifier<bool> isOnlineNotifier = ValueNotifier(false);

  final String currentUserId;
  final String currentUserRole;
  final String currentTeamId;

  LogController({
    required this.currentUserId,
    required this.currentUserRole,
    required this.currentTeamId,
  }) {
    _loadFromHiveFirst();
    syncWithCloud();
  }

  /// LANGKAH 3 (poin 1): selalu tampilkan cache lokal dulu, secepat mungkin.
  void _loadFromHiveFirst() {
    final localLogs = HiveService.getAllLogs()
        .where((log) => log.teamId == currentTeamId)
        .toList();
    logsNotifier.value = localLogs;
  }

  /// LANGKAH 3 (poin 3): cek koneksi, lalu tarik data terbaru dari MongoDB
  /// kalau online. Kalau offline atau koneksi gagal, aplikasi tetap
  /// berjalan normal dengan data Hive yang sudah ada (graceful degradation).
  Future<void> syncWithCloud() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    final hasConnection = connectivityResult != ConnectivityResult.none;

    if (!hasConnection) {
      isOnlineNotifier.value = false;
      return;
    }

    try {
      if (!MongoService.isConnected) {
        await MongoService.connect();
      }
      final cloudLogs = await MongoService.fetchLogsByTeam(currentTeamId);
      await HiveService.replaceAll(cloudLogs);
      logsNotifier.value = cloudLogs;
      isOnlineNotifier.value = true;
    } catch (e) {
      // Gagal konek ke MongoDB (misal: salah connection string, firewall,
      // atau internet putus di tengah jalan) -- tetap pakai data Hive lama,
      // jangan sampai aplikasi crash hanya karena cloud tidak terjangkau.
      isOnlineNotifier.value = false;
      debugPrint('Sync ke cloud gagal, lanjut mode offline: $e');
    }
  }

  /// CREATE. Mengembalikan true jika berhasil, false jika ditolak RBAC.
  Future<bool> addLog(String title, String desc) async {
    if (!AccessControlService.canPerform(
        currentUserRole, AccessControlService.actionCreate)) {
      return false;
    }

    final newLog = LogModel(
      title: title,
      description: desc,
      date: DateTime.now().toString(),
      authorId: currentUserId,
      teamId: currentTeamId,
      isPublic: false, // Task 5: Private by default
    );

    logsNotifier.value = [...logsNotifier.value, newLog];
    await HiveService.saveLog(newLog);

    if (isOnlineNotifier.value) {
      try {
        await MongoService.insertLog(newLog);
      } catch (e) {
        debugPrint('Gagal insert ke cloud, data tetap aman di Hive: $e');
      }
    }
    return true;
  }

  /// UPDATE. Owner-only sesuai Task 5 (lihat AccessControlService).
  Future<bool> updateLog(int index, String title, String desc) async {
    final target = logsNotifier.value[index];
    final isOwner = target.authorId == currentUserId;

    if (!AccessControlService.canPerform(
        currentUserRole, AccessControlService.actionUpdate,
        isOwner: isOwner)) {
      return false;
    }

    final updatedLog = LogModel(
      id: target.id,
      title: title,
      description: desc,
      date: DateTime.now().toString(),
      authorId: target.authorId,
      teamId: target.teamId,
      isPublic: target.isPublic,
    );

    final currentLogs = List<LogModel>.from(logsNotifier.value);
    currentLogs[index] = updatedLog;
    logsNotifier.value = currentLogs;
    await HiveService.saveLog(updatedLog);

    if (isOnlineNotifier.value) {
      try {
        await MongoService.updateLog(updatedLog);
      } catch (e) {
        debugPrint('Gagal update ke cloud, data tetap aman di Hive: $e');
      }
    }
    return true;
  }

  /// DELETE. Owner-only sesuai Task 5.
  Future<bool> removeLog(int index) async {
    final target = logsNotifier.value[index];
    final isOwner = target.authorId == currentUserId;

    if (!AccessControlService.canPerform(
        currentUserRole, AccessControlService.actionDelete,
        isOwner: isOwner)) {
      return false;
    }

    final currentLogs = List<LogModel>.from(logsNotifier.value);
    currentLogs.removeAt(index);
    logsNotifier.value = currentLogs;

    final hiveKey = target.id ?? '';
    if (hiveKey.isNotEmpty) {
      await HiveService.deleteLog(hiveKey);
    }

    if (isOnlineNotifier.value && target.id != null) {
      try {
        await MongoService.deleteLog(target.id!);
      } catch (e) {
        debugPrint('Gagal delete dari cloud: $e');
      }
    }
    return true;
  }

  /// Task 5: toggle status Public/Private. Owner-only.
  Future<bool> togglePublic(int index) async {
    final target = logsNotifier.value[index];
    final isOwner = target.authorId == currentUserId;

    if (!AccessControlService.canPerform(
        currentUserRole, AccessControlService.actionUpdate,
        isOwner: isOwner)) {
      return false;
    }

    final updatedLog = LogModel(
      id: target.id,
      title: target.title,
      description: target.description,
      date: target.date,
      authorId: target.authorId,
      teamId: target.teamId,
      isPublic: !target.isPublic,
    );

    final currentLogs = List<LogModel>.from(logsNotifier.value);
    currentLogs[index] = updatedLog;
    logsNotifier.value = currentLogs;
    await HiveService.saveLog(updatedLog);

    if (isOnlineNotifier.value) {
      try {
        await MongoService.updateLog(updatedLog);
      } catch (e) {
        debugPrint('Gagal update visibilitas ke cloud: $e');
      }
    }
    return true;
  }
}
