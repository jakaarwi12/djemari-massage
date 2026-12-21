import 'dart:convert';

import 'service_type.dart';

/// Batas bawah tiap rentang point.
///
/// Contoh: total 65 point masuk rentang `60-69` (indeks 1).
const List<int> kRevenueTierStarts = <int>[0, 60, 70, 80, 90];

/// Label rentang point yang ditampilkan ke pengguna.
const List<String> kRevenueTierLabels = <String>[
  '0-59',
  '60-69',
  '70-79',
  '80-89',
  '90+',
];

/// Tarif default diambil dari tabel pemilik (rumus_pendapatan).
///
/// Setiap baris berisi 5 tarif sesuai urutan [kRevenueTierLabels]:
/// `0-59`, `60-69`, `70-79`, `80-89`, `90+`.
/// Nilai ini hanya titik awal — pengguna bisa mengubah semuanya di
/// Pengaturan → Pendapatan.
const Map<String, List<int>> kDefaultRevenueRates = <String, List<int>>{
  // Menu Djemari Massage saat ini.
  'RF60': <int>[10500, 11250, 12500, 14250, 16500],
  'RF90': <int>[16050, 16800, 18050, 19800, 22050],
  'RE60': <int>[10500, 11250, 12500, 14250, 16500],
  'REO90': <int>[16050, 16800, 18050, 19800, 22050],
  'PS90': <int>[17400, 18150, 19400, 21150, 23400],
  'PS120': <int>[23550, 24300, 25550, 27300, 29550],
  'PSO120': <int>[23350, 24300, 25550, 27300, 29550],
  'TW60': <int>[12600, 13350, 14600, 16350, 18600],
  'TWP90': <int>[22200, 22950, 24200, 25950, 28200],
  'TWP120': <int>[26250, 27000, 28250, 30000, 32250],
  'TV90': <int>[20700, 21450, 22700, 24450, 26700],
  'KR90': <int>[20700, 21450, 22700, 24450, 26700],
  'KP90': <int>[20700, 21450, 22700, 24450, 26700],
  'PR90': <int>[20700, 21450, 22700, 24450, 26700],
  'PPR90': <int>[20700, 21450, 22700, 24450, 26700],
  'PH90': <int>[20700, 21450, 22700, 24450, 26700],
  'PPH90': <int>[20700, 21450, 22700, 24450, 26700],
  // Kode lama (data v1.0.0) supaya rekap lama tetap terhitung.
  'RE': <int>[10500, 11250, 12500, 14250, 16500],
  'REO': <int>[16050, 16800, 18050, 19800, 22050],
  'PS': <int>[17400, 18150, 19400, 21150, 23400],
  'PSO': <int>[23550, 24300, 25550, 27300, 29550],
  'TW': <int>[12600, 13350, 14600, 16350, 18600],
  'TWP': <int>[22200, 22950, 24200, 25950, 28200],
  'TWP+': <int>[26250, 27000, 28250, 30000, 32250],
  'V+': <int>[20700, 21450, 22700, 24450, 26700],
  'KP': <int>[20700, 21450, 22700, 24450, 26700],
  'PG': <int>[20700, 21450, 22700, 24450, 26700],
};

/// Konfigurasi tarif pendapatan per jenis treatment.
///
/// Rumus: `pendapatan = total point bulan itu × tarif sesuai rentang`.
class RevenueConfig {
  RevenueConfig([Map<String, List<int>>? rates])
    : rates = _normalizeMap(rates ?? kDefaultRevenueRates);

  final Map<String, List<int>> rates;

  static Map<String, List<int>> _normalizeMap(Map<String, List<int>> input) {
    final result = <String, List<int>>{};
    input.forEach((code, value) {
      final key = code.trim().toUpperCase();
      if (key.isEmpty) return;
      result[key] = _normalizeRates(value);
    });
    return result;
  }

  static List<int> _normalizeRates(List<int>? value) {
    final list = List<int>.filled(kRevenueTierLabels.length, 0);
    if (value == null) return list;
    for (var i = 0; i < list.length && i < value.length; i++) {
      final item = value[i];
      list[i] = item < 0 ? 0 : item;
    }
    return list;
  }

  /// Indeks rentang untuk total point tertentu.
  static int tierIndexFor(int totalQty) {
    if (totalQty >= 90) return 4;
    if (totalQty >= 80) return 3;
    if (totalQty >= 70) return 2;
    if (totalQty >= 60) return 1;
    return 0;
  }

  /// Label rentang, misalnya `60-69`.
  static String tierLabelFor(int totalQty) =>
      kRevenueTierLabels[tierIndexFor(totalQty)];

  List<int> ratesFor(String code) =>
      rates[code.trim().toUpperCase()] ??
      List<int>.filled(kRevenueTierLabels.length, 0);

  /// Tarif per point untuk treatment [code].
  ///
  /// Rentang tarif ditentukan dari [monthlyPoints], yaitu **total point
  /// seluruh treatment** pada bulan terpilih (bukan point treatment itu
  /// sendiri). Rentang yang sama dipakai untuk semua treatment.
  int rateFor(String code, int monthlyPoints) {
    if (monthlyPoints <= 0) return 0;
    return ratesFor(code)[tierIndexFor(monthlyPoints)];
  }

  /// Pendapatan satu treatment: [qty] point × tarif rentang [monthlyPoints].
  int revenueFor(String code, int qty, int monthlyPoints) {
    if (qty <= 0 || monthlyPoints <= 0) return 0;
    return qty * rateFor(code, monthlyPoints);
  }

  bool isConfigured(String code) => ratesFor(code).any((rate) => rate > 0);

  RevenueConfig withRate(String code, List<int> value) {
    final next = Map<String, List<int>>.from(rates);
    next[code.trim().toUpperCase()] = _normalizeRates(value);
    return RevenueConfig(next);
  }

  RevenueConfig reset() => RevenueConfig();

  Map<String, dynamic> toJson() => <String, dynamic>{
    for (final entry in rates.entries) entry.key: entry.value,
  };

  String encode() => jsonEncode(toJson());

  /// Membaca simpanan lokal. Tarif baru yang belum ada di simpanan otomatis
  /// memakai nilai default, dan nilai yang sudah diubah pengguna tetap dipakai.
  static RevenueConfig decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return RevenueConfig();
    try {
      final data = jsonDecode(raw);
      if (data is! Map) return RevenueConfig();
      final parsed = <String, List<int>>{};
      data.forEach((key, value) {
        if (value is List) {
          parsed[key.toString()] = value
              .map(
                (item) =>
                    item is num ? item.toInt() : int.tryParse('$item') ?? 0,
              )
              .toList();
        }
      });
      if (parsed.isEmpty) return RevenueConfig();
      return RevenueConfig(<String, List<int>>{
        ...kDefaultRevenueRates,
        ...parsed,
      });
    } catch (_) {
      return RevenueConfig();
    }
  }

  /// Menggabungkan tarif dari cloud dengan default, tanpa menghapus tarif
  /// yang belum ada di cloud.
  static RevenueConfig merge(
    RevenueConfig base,
    Map<String, List<int>>? remote,
  ) {
    if (remote == null || remote.isEmpty) return base;
    return RevenueConfig(<String, List<int>>{...base.rates, ...remote});
  }
}

/// Rincian pendapatan satu jenis treatment pada bulan terpilih.
class RevenueUsage {
  const RevenueUsage({
    required this.type,
    required this.qty,
    required this.monthlyPoints,
    required this.rate,
    required this.revenue,
  });

  final ServiceType type;
  final int qty;

  /// Total point seluruh treatment pada bulan terpilih.
  final int monthlyPoints;
  final int rate;
  final int revenue;

  bool get hasRate => rate > 0;
  String get tierLabel => RevenueConfig.tierLabelFor(monthlyPoints);
}
