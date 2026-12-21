import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_database.dart';
import '../data/report_repository.dart';
import '../models/daily_report.dart';
import '../models/revenue_config.dart';
import '../models/service_type.dart';
import '../models/type_usage.dart';
import '../services/auth_service.dart';
import '../services/legacy_migration.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_helper.dart';

/// Kesalahan yang aman ditampilkan langsung ke pengguna.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Sumber kebenaran tunggal untuk data catatan, jenis layanan, dan preferensi.
class AppState extends ChangeNotifier {
  AppState({required this.uid, ReportRepository? repository, SyncService? sync})
    : _repository =
          repository ?? ReportRepository(database: AppDatabase.forUser(uid)),
      _sync = sync;

  String get _ownerKey => 'owner_name_$uid';
  String get _revenueKey => 'revenue_rates_$uid';
  static const _autoUpdateKey = 'auto_update';

  final String uid;
  final ReportRepository _repository;
  final SyncService? _sync;

  bool _disposed = false;
  bool _initialized = false;
  bool _loading = true;
  bool _syncing = false;
  String? _initError;
  String? _syncError;
  DateTime? _lastSyncedAt;

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  List<DailyReport> _reports = const [];
  List<ServiceType> _serviceTypes = const [];
  List<DateTime> _monthsWithData = const [];
  String _ownerName = 'Arwis';
  bool _autoUpdate = true;
  RevenueConfig _revenue = RevenueConfig();

  bool get initialized => _initialized;
  bool get loading => _loading;
  bool get syncing => _syncing;
  bool get cloudEnabled => _sync != null;
  String? get initError => _initError;
  String? get syncError => _syncError;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  DateTime get selectedMonth => _selectedMonth;
  List<DailyReport> get reports => List.unmodifiable(_reports);
  List<ServiceType> get serviceTypes => List.unmodifiable(_serviceTypes);
  List<DateTime> get monthsWithData => List.unmodifiable(_monthsWithData);
  String get ownerName => _ownerName;
  bool get autoUpdate => _autoUpdate;
  RevenueConfig get revenue => _revenue;

  bool get selectedMonthIsCurrent =>
      isSameMonth(_selectedMonth, DateTime.now());

  int get totalServices =>
      _reports.fold(0, (total, report) => total + report.totalQty);

  int get activeDays => _reports.length;

  double get averagePerActiveDay =>
      activeDays == 0 ? 0 : totalServices / activeDays;

  int get daysInSelectedMonth => daysInMonth(_selectedMonth);

  int get todayServices {
    final today = DateTime.now();
    for (final report in _reports) {
      if (isSameDay(report.date, today)) return report.totalQty;
    }
    return 0;
  }

  bool get hasTodayReport {
    final today = DateTime.now();
    return _reports.any((report) => isSameDay(report.date, today));
  }

  List<int> get dailyTotals {
    final totals = List<int>.filled(daysInSelectedMonth, 0);
    for (final report in _reports) {
      if (report.date.month != _selectedMonth.month ||
          report.date.year != _selectedMonth.year) {
        continue;
      }
      final index = report.date.day - 1;
      if (index >= 0 && index < totals.length) {
        totals[index] += report.totalQty;
      }
    }
    return totals;
  }

  Map<String, int> get typeTotals {
    final totals = <String, int>{};
    for (final report in _reports) {
      for (final entry in report.items.entries) {
        if (entry.value <= 0) continue;
        totals[entry.key] = (totals[entry.key] ?? 0) + entry.value;
      }
    }
    return totals;
  }

  List<TypeUsage> get topTypes {
    final totals = typeTotals;
    final usages = totals.entries
        .map((entry) => TypeUsage(type: typeFor(entry.key), qty: entry.value))
        .toList();
    usages.sort((a, b) {
      final byQty = b.qty.compareTo(a.qty);
      if (byQty != 0) return byQty;
      return a.type.sortOrder.compareTo(b.type.sortOrder);
    });
    return usages;
  }

  TypeUsage? get favoriteType {
    final types = topTypes;
    return types.isEmpty ? null : types.first;
  }

  /// Total point bulan terpilih (dipakai untuk menentukan rentang tarif).
  int get monthlyPoints => totalServices;

  /// Rincian estimasi pendapatan tiap treatment pada bulan terpilih.
  ///
  /// Rentang tarif memakai [monthlyPoints] (total seluruh treatment sebulan),
  /// lalu tarif rentang itu dipakai untuk semua treatment.
  List<RevenueUsage> get revenueUsages {
    final totals = typeTotals;
    final points = monthlyPoints;
    final usages = <RevenueUsage>[];
    totals.forEach((code, qty) {
      usages.add(
        RevenueUsage(
          type: typeFor(code),
          qty: qty,
          monthlyPoints: points,
          rate: _revenue.rateFor(code, points),
          revenue: _revenue.revenueFor(code, qty, points),
        ),
      );
    });
    usages.sort((a, b) {
      final byRevenue = b.revenue.compareTo(a.revenue);
      if (byRevenue != 0) return byRevenue;
      return a.type.sortOrder.compareTo(b.type.sortOrder);
    });
    return usages;
  }

  /// Estimasi total pendapatan bulan terpilih.
  int get estimatedRevenue =>
      revenueUsages.fold(0, (total, usage) => total + usage.revenue);

  /// Estimasi pendapatan satu catatan, memakai rentang total point bulan
  /// berjalan untuk semua treatment.
  int revenueForReport(DailyReport report) {
    final points = monthlyPoints;
    var total = 0;
    for (final entry in report.activeItems) {
      total += entry.value * _revenue.rateFor(entry.key, points);
    }
    return total;
  }

  int get todayRevenue {
    final today = DateTime.now();
    for (final report in _reports) {
      if (isSameDay(report.date, today)) return revenueForReport(report);
    }
    return 0;
  }

  ServiceType typeFor(String code) {
    for (final type in _serviceTypes) {
      if (type.code == code) return type;
    }
    return ServiceType(
      code: code,
      name: '',
      color: AppColors.muted,
      sortOrder: 999,
    );
  }

  List<MapEntry<String, int>> sortedItems(DailyReport report) {
    final entries = report.activeItems;
    entries.sort((a, b) {
      final orderA = typeFor(a.key).sortOrder;
      final orderB = typeFor(b.key).sortOrder;
      final byOrder = orderA.compareTo(orderB);
      if (byOrder != 0) return byOrder;
      return a.key.compareTo(b.key);
    });
    return entries;
  }

  int cumulativeThrough(DailyReport report) {
    var total = 0;
    for (final item in _reports) {
      if (item.date.isAfter(report.date)) break;
      total += item.totalQty;
    }
    return total;
  }

  Future<void> init() async {
    try {
      // Mode lokal (Firebase belum aktif): bawa data v1.0.0 ke database lokal.
      if (_sync == null) {
        await LegacyMigration.run(_repository);
      }
      _serviceTypes = await _repository.getServiceTypes();
      _monthsWithData = await _repository.getMonthsWithData();
      await _loadReports(showLoading: false);

      final prefs = await SharedPreferences.getInstance();
      final savedName = prefs.getString(_ownerKey)?.trim() ?? '';
      final firebaseName =
          AuthService.instance.currentUser?.displayName?.trim() ?? '';
      _ownerName = savedName.isNotEmpty
          ? savedName
          : (firebaseName.isNotEmpty ? firebaseName : 'Arwis');
      _autoUpdate = prefs.getBool(_autoUpdateKey) ?? true;
      _revenue = RevenueConfig.decode(prefs.getString(_revenueKey));
    } catch (error, stack) {
      _initError = error.toString();
      debugPrint('❌ Gagal menyiapkan database: $error\n$stack');
    } finally {
      _initialized = true;
      _loading = false;
      _notify();
    }

    if (_sync != null) {
      unawaited(_syncRemote());
    }
  }

  Future<void> refresh() async {
    await _loadReports();
    if (_sync != null) {
      await _syncRemote();
    }
  }

  Future<void> _syncRemote() async {
    final sync = _sync;
    if (sync == null || _syncing) return;

    _syncing = true;
    _notify();

    try {
      final result = await sync.pullAll(_repository, replaceLocal: true);

      // Akun baru/kosong: bawa data lama lalu unggah ke cloud.
      if (result.remoteReports == 0) {
        await sync.migrateLegacyIfNeeded(_repository);
        final reports = await _repository.getAllReports();
        if (reports.isNotEmpty) await sync.pushReports(reports);
      }
      final types = await _repository.getServiceTypes();
      if (types.isNotEmpty) await sync.pushServiceTypes(types);

      // Tarif pendapatan: pakai data cloud kalau ada, kalau belum unggah
      // tarif lokal supaya setting pengguna ikut tersimpan.
      final remoteRates = await sync.pullRevenueRates();
      if (remoteRates != null && remoteRates.isNotEmpty) {
        _revenue = RevenueConfig.merge(_revenue, remoteRates);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_revenueKey, _revenue.encode());
        _notify();
      } else {
        await sync.pushRevenueRates(_revenue);
      }

      _lastSyncedAt = DateTime.now();
      _syncError = null;
      _serviceTypes = await _repository.getServiceTypes();
      await _loadReports(showLoading: false);
    } catch (error, stack) {
      _syncError = _friendlySyncError(error);
      debugPrint('⚠️ Sinkronisasi gagal: $error\n$stack');
    } finally {
      _syncing = false;
      _notify();
    }
  }

  void _pushRemote(Future<void> Function() action) {
    if (_sync == null) return;
    unawaited(_runRemote(action));
  }

  Future<void> _runRemote(Future<void> Function() action) async {
    try {
      await action();
      _lastSyncedAt = DateTime.now();
      _syncError = null;
    } catch (error, stack) {
      _syncError = _friendlySyncError(error);
      debugPrint('⚠️ Gagal mengirim ke Firestore: $error\n$stack');
    } finally {
      _notify();
    }
  }

  String _friendlySyncError(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('permission-denied')) {
      return 'Akses Firestore ditolak. Periksa aturan keamanan.';
    }
    if (text.contains('unavailable') ||
        text.contains('network') ||
        text.contains('timeout')) {
      return 'Tidak ada koneksi. Data lokal tetap aman.';
    }
    if (text.contains('failed-precondition')) {
      return 'Firestore belum siap. Aktifkan database Firestore.';
    }
    return 'Sinkronisasi gagal. Data lokal tetap aman.';
  }

  Future<void> selectMonth(DateTime month) async {
    _selectedMonth = DateTime(month.year, month.month);
    await _loadReports();
  }

  Future<void> goToPreviousMonth() async {
    await selectMonth(DateTime(_selectedMonth.year, _selectedMonth.month - 1));
  }

  Future<void> goToNextMonth() async {
    await selectMonth(DateTime(_selectedMonth.year, _selectedMonth.month + 1));
  }

  Future<void> _loadReports({bool showLoading = true}) async {
    if (showLoading) {
      _loading = true;
      _notify();
    }
    try {
      _reports = await _repository.getReportsForMonth(_selectedMonth);
      _monthsWithData = await _repository.getMonthsWithData();
      _initError = null;
    } catch (error, stack) {
      _initError = error.toString();
      debugPrint('❌ Gagal memuat catatan: $error\n$stack');
    } finally {
      _loading = false;
      _notify();
    }
  }

  Future<DailyReport?> findReport(DateTime date) =>
      _repository.getReportByDate(date);

  Future<void> saveReport(DailyReport report) async {
    await _repository.saveReport(report);
    _selectedMonth = DateTime(report.date.year, report.date.month);
    await _loadReports();
    _pushRemote(() => _sync!.pushReport(report));
  }

  Future<void> deleteReport(DailyReport report) async {
    final id = report.id;
    if (id == null) return;
    final date = report.storageDate;
    await _repository.deleteReport(id);
    await _loadReports();
    _pushRemote(() => _sync!.deleteReport(date));
  }

  Future<void> resetReports() async {
    await _repository.deleteAllReports();
    await _loadReports();
    _pushRemote(() => _sync!.deleteAllReports());
  }

  Future<void> _reloadServiceTypes() async {
    _serviceTypes = await _repository.getServiceTypes();
    _notify();
  }

  Future<void> addServiceType({
    required String code,
    String name = '',
    required Color color,
  }) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      throw const AppException('Kode layanan tidak boleh kosong.');
    }
    if (_serviceTypes.any((type) => type.code == normalized)) {
      throw AppException('Kode "$normalized" sudah dipakai.');
    }
    await _repository.addServiceType(
      ServiceType(
        code: normalized,
        name: name.trim(),
        color: color,
        sortOrder: _serviceTypes.length,
      ),
    );
    await _reloadServiceTypes();
    final created = _serviceTypes.firstWhere(
      (type) => type.code == normalized,
      orElse: () => ServiceType(
        code: normalized,
        name: name.trim(),
        color: color,
        sortOrder: _serviceTypes.length,
      ),
    );
    _pushRemote(() => _sync!.pushServiceType(created));
  }

  Future<void> updateServiceType(ServiceType updated) async {
    final normalized = updated.code.trim().toUpperCase();
    if (normalized.isEmpty) {
      throw const AppException('Kode layanan tidak boleh kosong.');
    }
    final duplicate = _serviceTypes.any(
      (type) => type.code == normalized && type.id != updated.id,
    );
    if (duplicate) {
      throw AppException('Kode "$normalized" sudah dipakai.');
    }
    final saved = updated.copyWith(code: normalized, name: updated.name.trim());
    await _repository.updateServiceType(saved);
    await _reloadServiceTypes();
    _pushRemote(() => _sync!.pushServiceType(saved));
  }

  Future<void> deleteServiceType(ServiceType type) async {
    final id = type.id;
    if (id == null) return;
    final code = type.code;
    await _repository.deleteServiceType(id);
    await _reloadServiceTypes();
    _pushRemote(() => _sync!.deleteServiceType(code));
  }

  Future<void> setOwnerName(String name) async {
    final value = name.trim();
    if (value.isEmpty) return;
    _ownerName = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ownerKey, value);
    _notify();
  }

  Future<void> setAutoUpdate(bool value) async {
    _autoUpdate = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoUpdateKey, value);
    _notify();
  }

  /// Menyimpan tarif pendapatan satu treatment.
  Future<void> setRevenueRates(String code, List<int> rates) async {
    _revenue = _revenue.withRate(code, rates);
    await _persistRevenue();
    _pushRemote(() => _sync!.pushRevenueRates(_revenue));
  }

  /// Menyimpan banyak tarif sekaligus.
  Future<void> setRevenueRatesBulk(Map<String, List<int>> rates) async {
    var next = _revenue;
    rates.forEach((code, value) {
      next = next.withRate(code, value);
    });
    _revenue = next;
    await _persistRevenue();
    _pushRemote(() => _sync!.pushRevenueRates(_revenue));
  }

  /// Mengembalikan semua tarif ke nilai default pemilik.
  Future<void> resetRevenueRates() async {
    _revenue = RevenueConfig();
    await _persistRevenue();
    _pushRemote(() => _sync!.pushRevenueRates(_revenue));
  }

  Future<void> _persistRevenue() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_revenueKey, _revenue.encode());
    _notify();
  }

  Future<String> exportJson() async {
    final allReports = await _repository.getAllReports();
    final payload = <String, dynamic>{
      'app': 'Djemari Massage',
      'uid': uid,
      'exportedAt': DateTime.now().toIso8601String(),
      'owner': _ownerName,
      'revenueRates': _revenue.toJson(),
      'serviceTypes': _serviceTypes
          .map(
            (type) => {
              'code': type.code,
              'name': type.name,
              'color': type.color.toARGB32(),
            },
          )
          .toList(),
      'reports': allReports
          .map(
            (report) => {
              'date': dayKey(report.date),
              'note': report.note,
              'items': report.items,
            },
          )
          .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
