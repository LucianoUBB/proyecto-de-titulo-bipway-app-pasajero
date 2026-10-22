import 'dart:convert';
import 'api_client.dart';

class SaldoService {
  static Future<double> getSaldo() async {
    final response = await ApiClient.get('/api/saldo');
    final data = jsonDecode(response.body);
    if (data['exito'] == true) {
      return (data['saldo'] ?? 0.0).toDouble();
    }
    return 0.0;
  }
}
