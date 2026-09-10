import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class RecargaService {
  static Future<Map<String, dynamic>> iniciarRecarga(double monto) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/recarga/iniciar'),
      headers: AuthService.authHeaders,
      body: jsonEncode({'monto': monto}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> recargaTest(double monto) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/recarga/test'),
      headers: AuthService.authHeaders,
      body: jsonEncode({'monto': monto}),
    ).timeout(const Duration(seconds: 10));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> verificarPago(String paymentId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/recarga/verificar/$paymentId'),
      headers: AuthService.authHeaders,
    );
    return jsonDecode(response.body);
  }

  static Future<List<Map<String, dynamic>>> historial() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/recarga/historial'),
      headers: AuthService.authHeaders,
    );
    final data = jsonDecode(response.body);
    if (data['exito'] == true) {
      return List<Map<String, dynamic>>.from(data['recargas'] ?? []);
    }
    return [];
  }
}
