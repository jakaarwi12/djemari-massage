import 'package:sqflite/sqflite.dart';

import '../models/daily_report.dart';
import '../models/service_type.dart';
import '../utils/date_helper.dart';
import 'app_database.dart';

/// Semua akses data untuk catatan harian dan jenis layanan.
class ReportRepository {
  ReportRepository({required AppDatabase database}) : _database = database;

  final AppDatabase _database;

  AppDatabase get database => _database;

  Future<List<ServiceType>> getServiceTypes() async {
    final db = await _database.database;
    final rows = await db.query(
      'service_types',
      orderBy: 'sort_order ASC, code ASC',
    );
    return rows.map(ServiceType.fromMap).toList();
  }

  Future<int> addServiceType(ServiceType type) async {
    final db = await _database.database;
    return db.insert('service_types', type.toMap());
  }

  /// Menyimpan atau memperbarui jenis layanan berdasarkan kode.
  Future<void> upsertServiceType(ServiceType type) async {
    final db = await _database.database;
    await db.insert(
      'service_types',
      type.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Mengganti seluruh daftar jenis layanan dengan data dari cloud.
  Future<void> replaceServiceTypes(List<ServiceType> types) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete('service_types');
      var order = 0;
      for (final type in types) {
        await txn.insert('service_types', {
          'code': type.code,
          'name': type.name,
          'color': type.color.toARGB32(),
          'sort_order': type.sortOrder >= 0 ? type.sortOrder : order,
        });
        order++;
      }
    });
  }

  Future<void> updateServiceType(ServiceType type) async {
    if (type.id == null) {
      throw ArgumentError('ServiceType.id wajib ada saat memperbarui.');
    }
    final db = await _database.database;
    await db.update(
      'service_types',
      type.toMap(),
      where: 'id = ?',
      whereArgs: [type.id],
    );
  }

  Future<void> deleteServiceType(int id) async {
    final db = await _database.database;
    await db.delete('service_types', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAllServiceTypes() async {
    final db = await _database.database;
    await db.delete('service_types');
  }

  Future<List<DailyReport>> getReportsForMonth(DateTime month) async {
    final db = await _database.database;
    final start = dayKey(DateTime(month.year, month.month, 1));
    final end = dayKey(DateTime(month.year, month.month + 1, 1));
    final rows = await db.query(
      'reports',
      where: 'date >= ? AND date < ?',
      whereArgs: [start, end],
      orderBy: 'date ASC',
    );
    return _hydrate(db, rows);
  }

  Future<List<DailyReport>> getAllReports() async {
    final db = await _database.database;
    final rows = await db.query('reports', orderBy: 'date ASC');
    return _hydrate(db, rows);
  }

  Future<DailyReport?> getReportByDate(DateTime date) async {
    final db = await _database.database;
    final rows = await db.query(
      'reports',
      where: 'date = ?',
      whereArgs: [dayKey(date)],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final hydrated = await _hydrate(db, rows);
    return hydrated.isEmpty ? null : hydrated.first;
  }

  Future<List<DateTime>> getMonthsWithData() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT DISTINCT substr(date, 1, 7) AS ym FROM reports ORDER BY ym DESC',
    );
    final months = <DateTime>[];
    for (final row in rows) {
      final value = row['ym'] as String? ?? '';
      final parts = value.split('-');
      if (parts.length != 2) continue;
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      if (year == null || month == null) continue;
      months.add(DateTime(year, month));
    }
    return months;
  }

  Future<int> saveReport(DailyReport report) async {
    final db = await _database.database;
    return db.transaction<int>((txn) async {
      final existing = await txn.query(
        'reports',
        columns: ['id'],
        where: 'date = ?',
        whereArgs: [report.storageDate],
        limit: 1,
      );

      final now = DateTime.now().toIso8601String();
      late final int reportId;

      if (existing.isNotEmpty) {
        reportId = existing.first['id'] as int;
        await txn.update(
          'reports',
          {'note': report.note, 'updated_at': now},
          where: 'id = ?',
          whereArgs: [reportId],
        );
        await txn.delete(
          'report_items',
          where: 'report_id = ?',
          whereArgs: [reportId],
        );
      } else {
        reportId = await txn.insert('reports', {
          'date': report.storageDate,
          'note': report.note,
          'created_at': now,
          'updated_at': now,
        });
      }

      for (final entry in report.items.entries) {
        if (entry.value <= 0) continue;
        await txn.insert('report_items', {
          'report_id': reportId,
          'code': entry.key,
          'qty': entry.value,
        });
      }

      return reportId;
    });
  }

  Future<void> deleteReport(int id) async {
    final db = await _database.database;
    await db.delete('reports', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAllReports() async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete('report_items');
      await txn.delete('reports');
    });
  }

  Future<List<DailyReport>> _hydrate(
    Database db,
    List<Map<String, Object?>> rows,
  ) async {
    if (rows.isEmpty) return const [];

    final ids = rows
        .map((row) => row['id'])
        .whereType<int>()
        .toList(growable: false);
    final itemsByReport = <int, Map<String, int>>{};

    if (ids.isNotEmpty) {
      final placeholders = List.filled(ids.length, '?').join(',');
      final itemRows = await db.query(
        'report_items',
        where: 'report_id IN ($placeholders)',
        whereArgs: ids,
        orderBy: 'id ASC',
      );
      for (final item in itemRows) {
        final reportId = item['report_id'] as int;
        final code = item['code'] as String? ?? '';
        final qty = item['qty'] as int? ?? 0;
        if (code.isEmpty || qty <= 0) continue;
        final map = itemsByReport.putIfAbsent(reportId, () => <String, int>{});
        map[code] = (map[code] ?? 0) + qty;
      }
    }

    return rows.map((row) {
      final id = row['id'] as int;
      return DailyReport(
        id: id,
        date: DateTime.parse(row['date'] as String),
        note: row['note'] as String? ?? '',
        items: itemsByReport[id] ?? const {},
      );
    }).toList();
  }
}
