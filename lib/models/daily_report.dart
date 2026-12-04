import '../utils/date_helper.dart';

/// Catatan satu hari. Satu tanggal hanya memiliki satu catatan; jika pengguna
/// menambah layanan lagi di tanggal yang sama, catatan akan diperbarui.
class DailyReport {
  DailyReport({
    this.id,
    required DateTime date,
    this.note = '',
    Map<String, int>? items,
  }) : date = startOfDay(date),
       items = Map<String, int>.from(items ?? const {});

  final int? id;
  final DateTime date;
  final String note;

  /// Kode layanan -> jumlah layanan pada hari itu.
  final Map<String, int> items;

  int get totalQty => items.values.fold(0, (total, qty) => total + qty);

  int get typeCount => items.values.where((qty) => qty > 0).length;

  List<MapEntry<String, int>> get activeItems {
    final entries = items.entries.where((entry) => entry.value > 0).toList();
    entries.sort((a, b) => a.key.compareTo(b.key));
    return entries;
  }

  DailyReport copyWith({
    int? id,
    DateTime? date,
    String? note,
    Map<String, int>? items,
  }) {
    return DailyReport(
      id: id ?? this.id,
      date: date ?? this.date,
      note: note ?? this.note,
      items: items ?? this.items,
    );
  }

  String get storageDate => dayKey(date);
}
