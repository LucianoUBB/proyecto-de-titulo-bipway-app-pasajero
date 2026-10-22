import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';
import 'local_database_service.dart';

/// Sincronización de la cola NFC local (mejora futura) cuando hay red.
/// Sin workmanager: solo listener de conectividad + timer periódico.
class BackgroundSyncService {
  static StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  static bool _isInitialized = false;
  static bool _isSyncing = false;
  static Timer? _periodicTimer;

  static Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
        (List<ConnectivityResult> results) {
          final hasConnection = results.any((r) => r != ConnectivityResult.none);
          if (hasConnection && !_isSyncing) {
            _syncPendingNfc();
          }
        },
      );

      _periodicTimer = Timer.periodic(
        const Duration(minutes: 5),
        (_) => _syncPendingNfc(),
      );

      _isInitialized = true;
    } catch (e) {
      // Error silencioso en produccion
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

  static Future<void> _syncPendingNfc() async {
    if (_isSyncing) return;
    if (!AuthService.isLoggedIn) return;

    _isSyncing = true;
    try {
      final hasConnection = await _checkConnection();
      if (!hasConnection) return;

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
    } catch (e) {
      // Error silencioso
    } finally {
      _isSyncing = false;
    }
  }

  static Future<void> syncNow() async {
    await _syncPendingNfc();
  }

  static void dispose() {
    _connectivitySubscription?.cancel();
    _periodicTimer?.cancel();
    _isInitialized = false;
  }
}
