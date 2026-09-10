import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';
import 'local_database_service.dart';
import 'background_sync_service.dart';

class OfflineService {
  static Future<void> queueTransaction({
    required String tipo,
    required Map<String, dynamic> datos,
  }) async {
    await LocalDatabaseService.insertPendingTransaction(
      tipo: tipo,
      datos: datos,
    );

    BackgroundSyncService.syncNow();
  }

  static Future<void> queueNfcTransaction({
    required int busId,
    required String direccion,
    required String rutUsuario,
    required double latitud,
    required double longitud,
  }) async {
    await LocalDatabaseService.insertNfcTransaction(
      busId: busId,
      direccion: direccion,
      rutUsuario: rutUsuario,
      latitud: latitud,
      longitud: longitud,
    );

    BackgroundSyncService.syncNow();
  }

  static Future<void> queueRecarga({
    required double monto,
    String? fintocPaymentId,
    String? linkPago,
  }) async {
    await LocalDatabaseService.insertPendingRecarga(
      monto: monto,
      fintocPaymentId: fintocPaymentId,
      linkPago: linkPago,
    );

    BackgroundSyncService.syncNow();
  }

  static Future<List<Map<String, dynamic>>> getPendingTransactions() async {
    return await LocalDatabaseService.getPendingTransactions();
  }

  static Future<int> getPendingCount() async {
    return await LocalDatabaseService.getPendingTransactionCount();
  }

  static Future<bool> hasPendingTransactions() async {
    final count = await LocalDatabaseService.getPendingTransactionCount();
    return count > 0;
  }

  static Future<bool> syncPendingTransactions() async {
    if (!AuthService.isLoggedIn) return false;

    try {
      await BackgroundSyncService.syncNow();
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<void> clearQueue() async {
    await LocalDatabaseService.clearSyncedTransactions();
  }

  static Future<Map<String, dynamic>> getStats() async {
    return await LocalDatabaseService.getDatabaseStats();
  }

  static Future<List<Map<String, dynamic>>> getSyncLog({int limite = 20}) async {
    return await LocalDatabaseService.getSyncLog(limite: limite);
  }
}
