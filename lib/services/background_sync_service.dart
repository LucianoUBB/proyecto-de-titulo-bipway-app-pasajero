import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:workmanager/workmanager.dart';
import '../config/api_config.dart';
import 'auth_service.dart';
import 'local_database_service.dart';

const String _syncTaskName = 'bipway-sync-pending';
const String _syncTaskTag = 'bipway-sync';

class BackgroundSyncService {
  static StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  static bool _isInitialized = false;
  static bool _isSyncing = false;
  static Timer? _periodicTimer;

  static Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await Workmanager().initialize(
        callbackDispatcher,
        isInDebugMode: false,
      );

      await Workmanager().registerPeriodicTask(
        _syncTaskName,
        _syncTaskName,
        frequency: const Duration(minutes: 15),
        tag: _syncTaskTag,
        constraints: Constraints(
          networkType: NetworkType.connected,
        ),
      );

      _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
        (List<ConnectivityResult> results) {
          final hasConnection = results.any((r) => r != ConnectivityResult.none);
          if (hasConnection && !_isSyncing) {
            _syncPendingTransactions();
          }
        },
      );

      _periodicTimer = Timer.periodic(
        const Duration(minutes: 5),
        (_) => _syncPendingTransactions(),
      );

      _isInitialized = true;
    } catch (e) {
      // Error silencioso en produccion
    }
  }

  static Future<void> _syncPendingTransactions() async {
    if (_isSyncing) return;
    if (!AuthService.isLoggedIn) return;

    _isSyncing = true;

    try {
      final hasConnection = await _checkConnection();
      if (!hasConnection) {
        _isSyncing = false;
        return;
      }

      await _syncPendingTrips();
      await _syncPendingNfc();
      await _syncPendingRecargas();

      await LocalDatabaseService.clearSyncedTransactions();
    } catch (e) {
      // Error silencioso
    } finally {
      _isSyncing = false;
    }
  }

  static Future<bool> _checkConnection() async {
    try {
      final result = await Connectivity().checkConnectivity();
      return result.any((r) => r != ConnectivityResult.none);
    } catch (e) {
      return false;
    }
  }

  static Future<void> _syncPendingTrips() async {
    final pending = await LocalDatabaseService.getPendingTransactions();
    if (pending.isEmpty) return;

    final subidas = <Map<String, dynamic>>[];
    final bajas = <Map<String, dynamic>>[];

    for (final tx in pending) {
      final datos = Map<String, dynamic>.from(
        Map<String, dynamic>.from(tx)['datos'] is String
            ? jsonDecode(tx['datos'] as String)
            : tx['datos'] as Map<String, dynamic>,
      );

      final tipo = tx['tipo'] as String;
      if (tipo == 'subida') {
        subidas.add({
          'tipo': tipo,
          'datos': datos,
          'timestamp_dispositivo': tx['timestamp_dispositivo'],
        });
      } else if (tipo == 'bajada') {
        bajas.add({
          'tipo': tipo,
          'datos': datos,
          'timestamp_dispositivo': tx['timestamp_dispositivo'],
        });
      }
    }

    int exitosos = 0;
    int fallidos = 0;

    if (subidas.isNotEmpty) {
      try {
        final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/api/sync/subir'),
          headers: AuthService.authHeaders,
          body: jsonEncode({'transacciones': subidas}),
        ).timeout(const Duration(seconds: 30));

        if (response.statusCode == 200) {
          for (final tx in pending.where((t) => t['tipo'] == 'subida')) {
            await LocalDatabaseService.markTransactionSynced(tx['id'] as int);
            exitosos++;
          }
        } else {
          fallidos += subidas.length;
        }
      } catch (e) {
        fallidos += subidas.length;
      }
    }

    if (bajas.isNotEmpty) {
      try {
        final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/api/sync/bajar'),
          headers: AuthService.authHeaders,
          body: jsonEncode({'transacciones': bajas}),
        ).timeout(const Duration(seconds: 30));

        if (response.statusCode == 200) {
          for (final tx in pending.where((t) => t['tipo'] == 'bajada')) {
            await LocalDatabaseService.markTransactionSynced(tx['id'] as int);
            exitosos++;
          }
        } else {
          fallidos += bajas.length;
        }
      } catch (e) {
        fallidos += bajas.length;
      }
    }

    await LocalDatabaseService.insertSyncLog(
      tipo: 'trips',
      registrosEnviados: subidas.length + bajas.length,
      registrosExitosos: exitosos,
      registrosFallidos: fallidos,
    );
  }

  static Future<void> _syncPendingNfc() async {
    final pending = await LocalDatabaseService.getPendingNfcTransactions();
    if (pending.isEmpty) return;

    int exitosos = 0;
    int fallidos = 0;

    for (final nfc in pending) {
      try {
        final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/api/viaje/bajada'),
          headers: AuthService.authHeaders,
          body: jsonEncode({
            'latitud': nfc['latitud'],
            'longitud': nfc['longitud'],
          }),
        ).timeout(const Duration(seconds: 30));

        if (response.statusCode == 200) {
          await LocalDatabaseService.markNfcTransactionSynced(nfc['id'] as int);
          exitosos++;
        } else {
          fallidos++;
        }
      } catch (e) {
        fallidos++;
      }
    }

    await LocalDatabaseService.insertSyncLog(
      tipo: 'nfc',
      registrosEnviados: pending.length,
      registrosExitosos: exitosos,
      registrosFallidos: fallidos,
    );
  }

  static Future<void> _syncPendingRecargas() async {
    final pending = await LocalDatabaseService.getPendingRecargas();
    if (pending.isEmpty) return;

    int exitosos = 0;
    int fallidos = 0;

    for (final recarga in pending) {
      try {
        final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/api/recarga/iniciar'),
          headers: AuthService.authHeaders,
          body: jsonEncode({'monto': recarga['monto']}),
        ).timeout(const Duration(seconds: 30));

        if (response.statusCode == 200 || response.statusCode == 201) {
          await LocalDatabaseService.updateRecargaStatus(recarga['id'] as int, 'procesada');
          exitosos++;
        } else {
          await LocalDatabaseService.incrementRecargaAttempts(recarga['id'] as int);
          fallidos++;
        }
      } catch (e) {
        await LocalDatabaseService.incrementRecargaAttempts(recarga['id'] as int);
        fallidos++;
      }
    }

    await LocalDatabaseService.insertSyncLog(
      tipo: 'recargas',
      registrosEnviados: pending.length,
      registrosExitosos: exitosos,
      registrosFallidos: fallidos,
    );
  }

  static Future<void> syncNow() async {
    await _syncPendingTransactions();
  }

  static Future<bool> hasPendingItems() async {
    final stats = await LocalDatabaseService.getDatabaseStats();
    return stats['total_pending'] > 0;
  }

  static Future<Map<String, dynamic>> getStats() async {
    return await LocalDatabaseService.getDatabaseStats();
  }

  static void dispose() {
    _connectivitySubscription?.cancel();
    _periodicTimer?.cancel();
    _isInitialized = false;
  }
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      await BackgroundSyncService.syncNow();
      return true;
    } catch (e) {
      return false;
    }
  });
}
