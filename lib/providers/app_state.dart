import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/report_repository.dart';
import '../models/daily_report.dart';
import '../models/service_type.dart';
import '../models/type_usage.dart';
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
  AppState({ReportRepository? repository})
    : _repository = repository ?? ReportRepository();

  static const _ownerKey = 'owner_name';
  static const _autoUpdateKey = 'auto_update';

  final ReportRepository _repository;

  bool _disposed = false;
  bool _initialized = false;
  bool _loading = true;
  String? _initError;

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  List<DailyReport> _reports = const [];
  List<ServiceType> _serviceTypes = const [];
  List<DateTime> _monthsWithData = const [];
  String _ownerName = 'Arwis';
  bool _autoUpdate = true;

  bool get initialized => _initialized;
  bool get loading => _loading;
  String? get initError => _initError;
  DateTime get selectedMonth => _selectedMonth;
  List<DailyReport> get reports => List.unmodifiable(_reports);
  List<ServiceType> get serviceTypes => List.unmodifiable(_serviceTypes);
  List<DateTime> get monthsWithData => List.unmodifiable(_monthsWithData);
  String get ownerName => _ownerName;
  bool get autoUpdate => _autoUpdate;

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
      _serviceTypes = await _repository.getServiceTypes();
      _monthsWithData = await _repository.getMonthsWithData();
      await _loadReports(showLoading: false);

      final prefs = await SharedPreferences.getInstance();
      final savedName = prefs.getString(_ownerKey)?.trim() ?? '';
      _ownerName = savedName.isEmpty ? 'Arwis' : savedName;
      _autoUpdate = prefs.getBool(_autoUpdateKey) ?? true;
    } catch (error, stack) {
      _initError = error.toString();
      debugPrint('❌ Gagal menyiapkan database: $error\n$stack');
    } finally {
      _initialized = true;
      _loading = false;
      _notify();
    }
  }

  Future<void> refresh() => _loadReports();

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
  }

  Future<void> deleteReport(DailyReport report) async {
    final id = report.id;
    if (id == null) return;
    await _repository.deleteReport(id);
    await _loadReports();
  }

  Future<void> resetReports() async {
    await _repository.deleteAllReports();
    await _loadReports();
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
    await _repository.updateServiceType(
      updated.copyWith(code: normalized, name: updated.name.trim()),
    );
    await _reloadServiceTypes();
  }

  Future<void> deleteServiceType(ServiceType type) async {
    final id = type.id;
    if (id == null) return;
    await _repository.deleteServiceType(id);
    await _reloadServiceTypes();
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

  Future<String> exportJson() async {
    final allReports = await _repository.getAllReports();
    final payload = <String, dynamic>{
      'app': 'Djemari Massage',
      'exportedAt': DateTime.now().toIso8601String(),
      'owner': _ownerName,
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
