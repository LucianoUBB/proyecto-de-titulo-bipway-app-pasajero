import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class LocalDatabaseService {
  static Database? _database;
  static const String _dbName = 'bipway_local.db';
  static const int _dbVersion = 1;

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
      CREATE TABLE pending_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tipo TEXT NOT NULL,
        datos TEXT NOT NULL,
        timestamp_dispositivo TEXT NOT NULL,
        sincronizado INTEGER DEFAULT 0,
        intentos INTEGER DEFAULT 0,
        ultimo_intento TEXT,
        error TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE pending_recargas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        monto REAL NOT NULL,
        fintoc_payment_id TEXT,
        link_pago TEXT,
        estado TEXT DEFAULT 'pendiente',
        timestamp TEXT NOT NULL,
        intentos INTEGER DEFAULT 0,
        ultimo_intento TEXT,
        error TEXT,
        created_at TEXT NOT NULL
      )
    ''');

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
    // Manejar migraciones futuras aqui
  }

  // =====================================================
  // PENDING TRANSACTIONS
  // =====================================================

  static Future<int> insertPendingTransaction({
    required String tipo,
    required Map<String, dynamic> datos,
  }) async {
    final db = await database;
    return await db.insert('pending_transactions', {
      'tipo': tipo,
      'datos': datos.toString(),
      'timestamp_dispositivo': DateTime.now().toIso8601String(),
      'sincronizado': 0,
      'intentos': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<List<Map<String, dynamic>>> getPendingTransactions() async {
    final db = await database;
    return await db.query(
      'pending_transactions',
      where: 'sincronizado = 0',
      orderBy: 'created_at ASC',
    );
  }

  static Future<int> getPendingTransactionCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM pending_transactions WHERE sincronizado = 0',
    );
    return result.first['count'] as int;
  }

  static Future<void> markTransactionSynced(int id) async {
    final db = await database;
    await db.update(
      'pending_transactions',
      {
        'sincronizado': 1,
        'ultimo_intento': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<void> markTransactionFailed(int id, String error) async {
    final db = await database;
    await db.update(
      'pending_transactions',
      {
        'intentos': 1,
        'ultimo_intento': DateTime.now().toIso8601String(),
        'error': error,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<void> incrementTransactionAttempts(int id) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE pending_transactions SET intentos = intentos + 1, ultimo_intento = ? WHERE id = ?',
      [DateTime.now().toIso8601String(), id],
    );
  }

  static Future<void> clearSyncedTransactions() async {
    final db = await database;
    await db.delete(
      'pending_transactions',
      where: 'sincronizado = 1',
    );
  }

  // =====================================================
  // PENDING RECARGAS
  // =====================================================

  static Future<int> insertPendingRecarga({
    required double monto,
    String? fintocPaymentId,
    String? linkPago,
  }) async {
    final db = await database;
    return await db.insert('pending_recargas', {
      'monto': monto,
      'fintoc_payment_id': fintocPaymentId,
      'link_pago': linkPago,
      'estado': 'pendiente',
      'timestamp': DateTime.now().toIso8601String(),
      'intentos': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<List<Map<String, dynamic>>> getPendingRecargas() async {
    final db = await database;
    return await db.query(
      'pending_recargas',
      where: 'estado = ?',
      whereArgs: ['pendiente'],
      orderBy: 'created_at ASC',
    );
  }

  static Future<void> updateRecargaStatus(int id, String estado, {String? error}) async {
    final db = await database;
    await db.update(
      'pending_recargas',
      {
        'estado': estado,
        'ultimo_intento': DateTime.now().toIso8601String(),
        if (error != null) 'error': error,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<void> incrementRecargaAttempts(int id) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE pending_recargas SET intentos = intentos + 1, ultimo_intento = ? WHERE id = ?',
      [DateTime.now().toIso8601String(), id],
    );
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

  static Future<Map<String, dynamic>> getDatabaseStats() async {
    final db = await database;

    final pendingTx = await getPendingTransactionCount();
    final pendingNfc = await getPendingNfcTransactionCount();
    final pendingRecargas = await getPendingRecargas();

    return {
      'pending_transactions': pendingTx,
      'pending_nfc_transactions': pendingNfc,
      'pending_recargas': pendingRecargas.length,
      'total_pending': pendingTx + pendingNfc + pendingRecargas.length,
    };
  }

  static Future<void> clearAll() async {
    final db = await database;
    await db.delete('pending_transactions');
    await db.delete('pending_recargas');
    await db.delete('nfc_transactions');
    await db.delete('sync_log');
  }
}
