import 'local_database_service.dart';
import 'background_sync_service.dart';

/// Cola NFC local ( mejora futura ): persiste eventos de paso NFC cuando no
/// hay red y dispara la sincronización.
class OfflineService {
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

  static Future<List<Map<String, dynamic>>> getSyncLog({int limite = 20}) async {
    return await LocalDatabaseService.getSyncLog(limite: limite);
  }
}
