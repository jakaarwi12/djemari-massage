import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Database lokal aplikasi. Setiap akun punya file database sendiri supaya
/// data antar pengguna tidak pernah tercampur di perangkat yang sama.
class AppDatabase {
  AppDatabase._(this._fileName);

  final String _fileName;
  Database? _database;

  static final Map<String, AppDatabase> _instances = {};

  /// Database khusus satu akun Firebase.
  static AppDatabase forUser(String uid) {
    final safe = _safeName(uid);
    return _instances.putIfAbsent(
      'user:$safe',
      () => AppDatabase._('djemari_$safe.db'),
    );
  }

  /// Database versi lama (sebelum ada login), dipakai sekali untuk migrasi.
  static AppDatabase legacy() => _instances.putIfAbsent(
    'legacy',
    () => AppDatabase._('djemari_massage.db'),
  );

  static String _safeName(String value) {
    final cleaned = value.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
    return cleaned.isEmpty ? 'local' : cleaned;
  }

  Future<String> get _path async => join(await getDatabasesPath(), _fileName);

  Future<bool> get exists async => databaseExists(await _path);

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final path = await _path;
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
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

    // Daftar menu Djemari Massage (Semarang).
    const defaults = <(String, String, int)>[
      ('RF60', 'Refleksi 60 menit', 0xFF0E7C66),
      ('RF90', 'Refleksi 90 menit', 0xFF2A9D8F),
      ('PS90', 'Pijat Sehat 90 menit', 0xFFE76F51),
      ('PS120', 'Pijat Sehat 120 menit', 0xFFF4A261),
      ('TW60', 'Totok Wajah 60 menit', 0xFFE9C46A),
      ('TWP90', 'Totok Wajah Prima 90 menit', 0xFF8AB17D),
      ('TWP120', 'Totok Wajah Prima 120 menit', 0xFF6D597A),
      ('TV90', 'Terapi V Prima 90 menit', 0xFFB56576),
      ('KR90', 'Kerik Prima 90 menit', 0xFF4D908E),
      ('PR90', 'Pijat Panggil Rumah 90 menit', 0xFF577590),
      ('PH90', 'Pijat Panggil Hotel 90 menit', 0xFFF9844A),
    ];

    var order = 0;
    for (final (code, name, color) in defaults) {
      await db.insert('service_types', {
        'code': code,
        'name': name,
        'color': color,
        'sort_order': order++,
      });
    }
  }
}
