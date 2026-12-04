import 'service_type.dart';

/// Ringkasan pemakaian satu jenis layanan pada bulan yang sedang dilihat.
class TypeUsage {
  const TypeUsage({required this.type, required this.qty});

  final ServiceType type;
  final int qty;
}
