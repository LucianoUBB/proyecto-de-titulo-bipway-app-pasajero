import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class SaldoService {
  static Future<double> getSaldo() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/saldo'),
      headers: AuthService.authHeaders,
    );
    final data = jsonDecode(response.body);
    if (data['exito'] == true) {
      return (data['saldo'] ?? 0.0).toDouble();
    }
    return 0.0;
  }
}
