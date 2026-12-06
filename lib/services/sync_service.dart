import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/report_repository.dart';
import '../models/daily_report.dart';
import '../models/revenue_config.dart';
import '../models/service_type.dart';
import 'legacy_migration.dart';

/// Hasil tarik data dari Firestore.
class SyncResult {
  const SyncResult({required this.remoteReports, required this.remoteTypes});

  final int remoteReports;
  final int remoteTypes;

  bool get remoteIsEmpty => remoteReports == 0 && remoteTypes == 0;
}

/// Sinkronisasi data satu akun ke Firestore.
///
/// Struktur:
///   djemari_users/{uid}/reports/{yyyy-MM-dd}
///   djemari_users/{uid}/serviceTypes/{kode}
///
/// Setiap pengguna hanya bisa membaca dan menulis foldernya sendiri melalui
/// aturan keamanan Firestore.
class SyncService {
  SyncService({required this.uid, FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final String uid;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> get _user =>
      _db.collection('djemari_users').doc(uid);

  CollectionReference<Map<String, dynamic>> get _reports =>
      _user.collection('reports');

  CollectionReference<Map<String, dynamic>> get _types =>
      _user.collection('serviceTypes');

  /// Menarik data dari server lalu mengganti cache lokal.
  ///
  /// Kalau perangkat sedang offline, method ini melempar error dan data lokal
  /// tetap dipakai. Data yang belum terkirim tetap antre di Firestore SDK.
  Future<SyncResult> pullAll(
    ReportRepository repository, {
    bool replaceLocal = true,
  }) async {
    try {
      await _db.waitForPendingWrites().timeout(const Duration(seconds: 8));
    } catch (_) {
      // Tidak apa-apa; server get di bawah akan memastikan koneksi.
    }

    final snapshots = await Future.wait([
      _types.get(const GetOptions(source: Source.server)),
      _reports.get(const GetOptions(source: Source.server)),
    ]);
    final typeSnapshot = snapshots[0];
    final reportSnapshot = snapshots[1];

    final types = <ServiceType>[];
    for (final doc in typeSnapshot.docs) {
      final type = _typeFromMap(doc.id, doc.data());
      if (type != null) types.add(type);
    }

    final reports = <DailyReport>[];
    for (final doc in reportSnapshot.docs) {
      final report = _reportFromMap(doc.id, doc.data());
      if (report != null) reports.add(report);
    }

    if (replaceLocal) {
      if (reports.isNotEmpty) {
        await repository.deleteAllReports();
        for (final report in reports) {
          await repository.saveReport(report);
        }
      }
      if (types.isNotEmpty) {
        await repository.replaceServiceTypes(types);
      }
    } else {
      for (final type in types) {
        await repository.upsertServiceType(type);
      }
      for (final report in reports) {
        await repository.saveReport(report);
      }
    }

    return SyncResult(remoteReports: reports.length, remoteTypes: types.length);
  }

  Future<void> pushAll(ReportRepository repository) async {
    await pushServiceTypes(await repository.getServiceTypes());
    await pushReports(await repository.getAllReports());
  }

  Future<void> pushReports(List<DailyReport> reports) async {
    for (var start = 0; start < reports.length; start += 400) {
      final batch = _db.batch();
      for (final report in reports.skip(start).take(400)) {
        batch.set(
          _reports.doc(report.storageDate),
          _reportToMap(report),
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    }
  }

  Future<void> pushServiceTypes(List<ServiceType> types) async {
    for (var start = 0; start < types.length; start += 400) {
      final batch = _db.batch();
      for (final type in types.skip(start).take(400)) {
        batch.set(
          _types.doc(_docId(type.code)),
          _typeToMap(type),
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    }
  }

  Future<void> pushReport(DailyReport report) {
    return _reports
        .doc(report.storageDate)
        .set(_reportToMap(report), SetOptions(merge: true));
  }

  Future<void> deleteReport(String date) => _reports.doc(date).delete();

  Future<void> deleteAllReports() async {
    final snapshot = await _reports.get();
    for (var start = 0; start < snapshot.docs.length; start += 400) {
      final batch = _db.batch();
      for (final doc in snapshot.docs.skip(start).take(400)) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }

  Future<void> pushServiceType(ServiceType type) {
    return _types
        .doc(_docId(type.code))
        .set(_typeToMap(type), SetOptions(merge: true));
  }

  Future<void> deleteServiceType(String code) =>
      _types.doc(_docId(code)).delete();

  /// Tarif pendapatan tersimpan di dokumen utama pengguna.
  Future<Map<String, List<int>>?> pullRevenueRates() async {
    final snapshot = await _user.get(const GetOptions(source: Source.server));
    final raw = snapshot.data()?['revenueRates'];
    if (raw is! Map) return null;
    final result = <String, List<int>>{};
    raw.forEach((key, value) {
      if (value is! List) return;
      final code = key.toString().trim().toUpperCase();
      if (code.isEmpty) return;
      result[code] = value
          .map(
            (item) => item is num ? item.toInt() : int.tryParse('$item') ?? 0,
          )
          .toList();
    });
    return result;
  }

  Future<void> pushRevenueRates(RevenueConfig config) {
    return _user.set(<String, dynamic>{
      'revenueRates': config.toJson(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Menyalin data dari database lama (v1.0.0) ke akun pertama yang login.
  Future<void> migrateLegacyIfNeeded(ReportRepository repository) =>
      LegacyMigration.run(repository);

  String _docId(String code) => code.replaceAll('/', '_');

  Map<String, dynamic> _reportToMap(DailyReport report) => {
    'date': report.storageDate,
    'note': report.note,
    'items': report.items,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  DailyReport? _reportFromMap(String id, Map<String, dynamic> data) {
    final rawDate = (data['date'] as String?)?.trim();
    final date = DateTime.tryParse(rawDate?.isNotEmpty == true ? rawDate! : id);
    if (date == null) return null;

    final items = <String, int>{};
    final rawItems = data['items'];
    if (rawItems is Map) {
      rawItems.forEach((key, value) {
        final code = key.toString().trim();
        final qty = value is num ? value.toInt() : int.tryParse('$value');
        if (code.isNotEmpty && qty != null && qty > 0) {
          items[code] = qty;
        }
      });
    }

    return DailyReport(
      date: date,
      note: (data['note'] as String? ?? '').trim(),
      items: items,
    );
  }

  Map<String, dynamic> _typeToMap(ServiceType type) => {
    'code': type.code,
    'name': type.name,
    'color': type.color.toARGB32(),
    'sortOrder': type.sortOrder,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  ServiceType? _typeFromMap(String id, Map<String, dynamic> data) {
    final code = (data['code'] as String? ?? id).trim();
    if (code.isEmpty) return null;
    final rawColor = data['color'];
    final color = rawColor is num
        ? rawColor.toInt()
        : int.tryParse('$rawColor') ?? 0xFF0E7C66;
    final rawOrder = data['sortOrder'];
    final order = rawOrder is num
        ? rawOrder.toInt()
        : int.tryParse('$rawOrder') ?? 0;
    return ServiceType(
      code: code,
      name: (data['name'] as String? ?? '').trim(),
      color: Color(color),
      sortOrder: order,
    );
  }
}
