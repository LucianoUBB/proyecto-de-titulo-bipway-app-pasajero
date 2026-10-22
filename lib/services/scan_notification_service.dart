import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

/// Servicio para que el frontend verifique si su QR/NFC fue escaneado.
/// El frontend hace polling cada 2 segundos contra el backend.
class ScanNotificationService {
  /// Verificar si el QR/NFC del pasajero fue escaneado recientemente.
  static Future<bool> verificarEscaneo(int userId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/scan-check/$userId'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['escaneado'] == true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}
