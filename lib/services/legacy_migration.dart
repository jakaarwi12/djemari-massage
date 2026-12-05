import '../data/app_database.dart';
import '../data/report_repository.dart';

/// Menyalin data dari database v1.0.0 (`djemari_massage.db`) ke database
/// akun yang sedang dipakai. Hanya berjalan kalau database tujuan masih kosong.
class LegacyMigration {
  LegacyMigration._();

  static Future<void> run(ReportRepository repository) async {
    final existing = await repository.getAllReports();
    if (existing.isNotEmpty) return;

    // Sumber yang mungkin: database v1.0.0 dan database mode lokal.
    final candidates = [AppDatabase.legacy(), AppDatabase.forUser('local')];

    for (final source in candidates) {
      if (identical(source, repository.database)) continue;
      if (!await source.exists) continue;

      final sourceRepository = ReportRepository(database: source);
      final reports = await sourceRepository.getAllReports();
      if (reports.isEmpty) {
        await source.close();
        continue;
      }

      final sourceTypes = await sourceRepository.getServiceTypes();
      final usedCodes = <String>{
        for (final report in reports) ...report.activeItems.map((e) => e.key),
      };

      // Hanya bawa jenis layanan lama yang benar-benar dipakai di catatan.
      for (final type in sourceTypes) {
        if (usedCodes.contains(type.code)) {
          await repository.upsertServiceType(type);
        }
      }
      for (final report in reports) {
        await repository.saveReport(report);
      }

      // Kosongkan sumber supaya data tidak ikut tersalin ke akun lain yang
      // login di perangkat yang sama.
      await sourceRepository.deleteAllReports();
      await sourceRepository.deleteAllServiceTypes();

      await source.close();
      return;
    }
  }
}
