import 'dart:convert';
import 'api_client.dart';

/// Bajada directa al backend para la pantalla de prueba NFC.
/// Sin cola offline (el NFC del pasajero es una mejora futura; el cobro
/// real lo hace el validador en el bus).
class NfcBajadaApi {
  static Future<Map<String, dynamic>> registrarBajada({
    required double latitud,
    required double longitud,
    int? viajeId,
  }) async {
    final response = await ApiClient.post(
      '/api/viaje/bajada',
      body: {
        if (viajeId != null) 'viaje_id': viajeId,
        'latitud': latitud,
        'longitud': longitud,
      },
    );
    return jsonDecode(response.body);
  }
}
