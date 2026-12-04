import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Database lokal aplikasi. Data tersimpan di perangkat, tidak butuh internet.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'djemari_massage.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE service_types (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL DEFAULT '',
        color INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE reports (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        note TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE report_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        report_id INTEGER NOT NULL,
        code TEXT NOT NULL,
        qty INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (report_id) REFERENCES reports (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX idx_reports_date ON reports (date)');
    await db.execute(
      'CREATE INDEX idx_report_items_report ON report_items (report_id)',
    );

    // Jenis refleksi bawaan, mengikuti singkatan yang biasa dipakai pemilik.
    const defaults = <(String, int)>[
      ('Ps', 0xFF0E7C66),
      ('Pso', 0xFF2A9D8F),
      ('Re', 0xFFE76F51),
      ('Twp', 0xFFF4A261),
      ('Twp+', 0xFFE9C46A),
      ('Tw', 0xFF8AB17D),
      ('Reo', 0xFF6D597A),
      ('PPR', 0xFFB56576),
      ('Kp', 0xFF4D908E),
      ('S', 0xFF577590),
      ('L', 0xFFF9844A),
    ];

    var order = 0;
    for (final (code, color) in defaults) {
      await db.insert('service_types', {
        'code': code,
        'name': '',
        'color': color,
        'sort_order': order++,
      });
    }
  }
}
