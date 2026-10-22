import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Base local del pasajero. Solo persiste eventos NFC (cola de mejora futura)
/// y el log de sincronizaciones.
class LocalDatabaseService {
  static Database? _database;
  static const String _dbName = 'bipway_local.db';
  static const int _dbVersion = 2;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE sync_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tipo TEXT NOT NULL,
        registros_enviados INTEGER DEFAULT 0,
        registros_exitosos INTEGER DEFAULT 0,
        registros_fallidos INTEGER DEFAULT 0,
        timestamp TEXT NOT NULL,
        error TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE nfc_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bus_id INTEGER,
        direccion TEXT,
        rut_usuario TEXT,
        latitud REAL,
        longitud REAL,
        timestamp TEXT NOT NULL,
        sincronizado INTEGER DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // v2: se eliminaron las colas legacy (pending_transactions, pending_recargas)
    for (final tabla in ['pending_transactions', 'pending_recargas']) {
      await db.execute('DROP TABLE IF EXISTS $tabla');
    }
  }

  // =====================================================
  // NFC TRANSACTIONS
  // =====================================================

  static Future<int> insertNfcTransaction({
    required int busId,
    required String direccion,
    required String rutUsuario,
    required double latitud,
    required double longitud,
  }) async {
    final db = await database;
    return await db.insert('nfc_transactions', {
      'bus_id': busId,
      'direccion': direccion,
      'rut_usuario': rutUsuario,
      'latitud': latitud,
      'longitud': longitud,
      'timestamp': DateTime.now().toIso8601String(),
      'sincronizado': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<List<Map<String, dynamic>>> getPendingNfcTransactions() async {
    final db = await database;
    return await db.query(
      'nfc_transactions',
      where: 'sincronizado = 0',
      orderBy: 'created_at ASC',
    );
  }

  static Future<void> markNfcTransactionSynced(int id) async {
    final db = await database;
    await db.update(
      'nfc_transactions',
      {'sincronizado': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<int> getPendingNfcTransactionCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM nfc_transactions WHERE sincronizado = 0',
    );
    return result.first['count'] as int;
  }

  // =====================================================
  // SYNC LOG
  // =====================================================

  static Future<void> insertSyncLog({
    required String tipo,
    required int registrosEnviados,
    required int registrosExitosos,
    required int registrosFallidos,
    String? error,
  }) async {
    final db = await database;
    await db.insert('sync_log', {
      'tipo': tipo,
      'registros_enviados': registrosEnviados,
      'registros_exitosos': registrosExitosos,
      'registros_fallidos': registrosFallidos,
      'timestamp': DateTime.now().toIso8601String(),
      'error': error,
    });
  }

  static Future<List<Map<String, dynamic>>> getSyncLog({int limite = 50}) async {
    final db = await database;
    return await db.query(
      'sync_log',
      orderBy: 'timestamp DESC',
      limit: limite,
    );
  }

  // =====================================================
  // UTILIDADES
  // =====================================================

  static Future<void> clearAll() async {
    final db = await database;
    await db.delete('nfc_transactions');
    await db.delete('sync_log');
  }
}
