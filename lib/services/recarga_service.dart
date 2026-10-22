import 'dart:convert';
import 'api_client.dart';

class RecargaService {
  static Future<Map<String, dynamic>> iniciarRecarga(double monto) async {
    final response = await ApiClient.post(
      '/api/recarga/iniciar',
      body: {'monto': monto},
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> recargaTest(double monto) async {
    final response = await ApiClient.post(
      '/api/recarga/test',
      body: {'monto': monto},
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> verificarPago(String paymentId) async {
    final response = await ApiClient.get('/api/recarga/verificar/$paymentId');
    return jsonDecode(response.body);
  }

  static Future<List<Map<String, dynamic>>> historial() async {
    final response = await ApiClient.get('/api/recarga/historial');
    final data = jsonDecode(response.body);
    if (data['exito'] == true) {
      return List<Map<String, dynamic>>.from(data['recargas'] ?? []);
    }
    return [];
  }
}
