import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class DeudaService {
  static Future<Map<String, dynamic>> verificarDeuda() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/usuario/deuda'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          return data['deuda'];
        }
      }
      return {'tiene_deuda': false, 'saldo_actual': 0.0, 'monto_deuda': 0.0};
    } catch (e) {
      return {'tiene_deuda': false, 'saldo_actual': 0.0, 'monto_deuda': 0.0};
    }
  }

  static Future<Map<String, dynamic>> registrarPagoEfectivo({
    required String rutPasajero,
    required double monto,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/chofer/pago-efectivo'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'rut_pasajero': rutPasajero,
          'monto': monto,
        }),
      ).timeout(const Duration(seconds: 10));

      return jsonDecode(response.body);
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexion: $e'};
    }
  }
}
