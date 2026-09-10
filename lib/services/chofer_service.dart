import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class ChoferService {
  static Future<Map<String, dynamic>> iniciarJornada(String idBus) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/chofer/jornada/iniciar'),
      headers: AuthService.authHeaders,
      body: jsonEncode({'id_bus': idBus}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> cerrarJornada() async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/chofer/jornada/cerrar'),
      headers: AuthService.authHeaders,
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> jornadaActual() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/chofer/jornada/actual'),
      headers: AuthService.authHeaders,
    );
    return jsonDecode(response.body);
  }
}
