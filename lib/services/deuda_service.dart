import 'dart:convert';
import 'api_client.dart';

class DeudaService {
  static Future<Map<String, dynamic>> verificarDeuda() async {
    try {
      final response = await ApiClient.get('/api/usuario/deuda');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          return data['deuda'];
        }
      }
      return {'tiene_deuda': false, 'saldo_actual': 0.0, 'monto_deuda': 0.0, 'suspension_deuda': false};
    } catch (e) {
      return {'tiene_deuda': false, 'saldo_actual': 0.0, 'monto_deuda': 0.0, 'suspension_deuda': false};
    }
  }
}
