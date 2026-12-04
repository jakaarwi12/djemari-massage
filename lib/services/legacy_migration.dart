import '../data/app_database.dart';
import '../data/report_repository.dart';

/// Menyalin data dari database v1.0.0 (`djemari_massage.db`) ke database
/// akun yang sedang dipakai. Hanya berjalan kalau database tujuan masih kosong.
class LegacyMigration {
  LegacyMigration._();

  static Future<void> run(ReportRepository repository) async {
    final existing = await repository.getAllReports();
    if (existing.isNotEmpty) return;

    final legacy = AppDatabase.legacy();
    if (!await legacy.exists) return;

    final legacyRepository = ReportRepository(database: legacy);
    final reports = await legacyRepository.getAllReports();
    if (reports.isEmpty) {
      await legacy.close();
      return;
    }

    final legacyTypes = await legacyRepository.getServiceTypes();
    final usedCodes = <String>{
      for (final report in reports) ...report.activeItems.map((e) => e.key),
    };

    // Hanya bawa jenis layanan lama yang benar-benar dipakai di catatan.
    for (final type in legacyTypes) {
      if (usedCodes.contains(type.code)) {
        await repository.upsertServiceType(type);
      }
    }
    for (final report in reports) {
      await repository.saveReport(report);
    }

    await legacy.close();
  }
}
