import 'package:flutter/material.dart';

/// Satu jenis layanan refleksi, misalnya `Ps`, `Pso`, `Re`, `Twp`.
class ServiceType {
  const ServiceType({
    this.id,
    required this.code,
    this.name = '',
    required this.color,
    required this.sortOrder,
  });

  final int? id;
  final String code;
  final String name;
  final Color color;
  final int sortOrder;

  bool get hasName => name.trim().isNotEmpty;

  String get displayName => hasName ? name.trim() : code;

  ServiceType copyWith({
    int? id,
    String? code,
    String? name,
    Color? color,
    int? sortOrder,
  }) {
    return ServiceType(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      color: color ?? this.color,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  factory ServiceType.fromMap(Map<String, Object?> map) {
    return ServiceType(
      id: map['id'] as int?,
      code: (map['code'] as String? ?? '').trim(),
      name: (map['name'] as String? ?? '').trim(),
      color: Color(map['color'] as int? ?? 0xFF0E7C66),
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id != null) 'id': id,
      'code': code,
      'name': name,
      'color': color.toARGB32(),
      'sort_order': sortOrder,
    };
  }
}
