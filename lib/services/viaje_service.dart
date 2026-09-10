import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/viaje.dart';
import 'auth_service.dart';
import 'offline_service.dart';

class ViajeService {
  static Future<Map<String, dynamic>> registrarSubida({
    required String tokenQr,
    required double latitud,
    required double longitud,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/viaje/subida'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'token_qr': tokenQr,
          'latitud': latitud,
          'longitud': longitud,
        }),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);

      if (response.statusCode == 402) {
        return {
          'exito': false,
          'mensaje': data['mensaje'] ?? 'Tienes deuda pendiente',
          'deuda': data['deuda'],
          'requiere_pago': true,
        };
      }

      if (response.statusCode == 201 || response.statusCode == 200) {
        return data;
      }

      return data;
    } catch (e) {
      await OfflineService.queueTransaction(
        tipo: 'subida',
        datos: {
          'token_qr': tokenQr,
          'latitud': latitud,
          'longitud': longitud,
        },
      );
      return {
        'exito': true,
        'mensaje': 'Transaccion guardada localmente. Se sincronizara cuando haya red.',
        'offline': true,
      };
    }
  }

  static Future<Map<String, dynamic>> registrarBajada({
    required double latitud,
    required double longitud,
    int? viajeId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/viaje/bajada'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          if (viajeId != null) 'viaje_id': viajeId,
          'latitud': latitud,
          'longitud': longitud,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      throw Exception('Error del servidor');
    } catch (e) {
      await OfflineService.queueTransaction(
        tipo: 'bajada',
        datos: {
          'latitud': latitud,
          'longitud': longitud,
          'viaje_id': viajeId,
        },
      );
      return {
        'exito': true,
        'mensaje': 'Transaccion guardada localmente. Se sincronizara cuando haya red.',
        'offline': true,
      };
    }
  }

  static Future<Map<String, dynamic>> registrarBajadaNfc({
    required int busId,
    required String direccion,
    required double latitud,
    required double longitud,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/viaje/bajada'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'latitud': latitud,
          'longitud': longitud,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      throw Exception('Error del servidor');
    } catch (e) {
      await OfflineService.queueNfcTransaction(
        busId: busId,
        direccion: direccion,
        rutUsuario: AuthService.usuario?.rut ?? '',
        latitud: latitud,
        longitud: longitud,
      );
      return {
        'exito': true,
        'mensaje': 'Transaccion NFC guardada localmente. Se sincronizara cuando haya red.',
        'offline': true,
      };
    }
  }

  static Future<Map<String, dynamic>> registrarPasoNodo({
    required int viajeId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/viaje/paso-nodo'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'viaje_id': viajeId,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return jsonDecode(response.body);
    } catch (e) {
      return {
        'exito': false,
        'mensaje': 'Error al registrar paso de nodo: $e',
      };
    }
  }

  static Future<Viaje?> viajeActivo() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/viaje/activo'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 10));
      final data = jsonDecode(response.body);
      if (data['exito'] == true && data['viaje'] != null) {
        return Viaje.fromJson(data['viaje']);
      }
    } catch (e) {}
    return null;
  }

  static Future<List<Viaje>> historial({int limite = 20}) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/viaje/historial?limite=$limite'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 10));
      final data = jsonDecode(response.body);
      if (data['exito'] == true) {
        return (data['viajes'] as List).map((v) => Viaje.fromJson(v)).toList();
      }
    } catch (e) {}
    return [];
  }

  static Future<void> syncPendingTransactions() async {
    await OfflineService.syncPendingTransactions();
  }

  static Future<Map<String, dynamic>> getOfflineStats() async {
    return await OfflineService.getStats();
  }

  static Future<Map<String, dynamic>> simularBajada({int tramoBajada = 400}) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/simular/bajada'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'tramo_bajada': tramoBajada}),
      ).timeout(const Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error: $e'};
    }
  }

  static Future<Map<String, dynamic>> simularSubida({int tramoSubida = 1}) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/simular/subida'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'tramo_subida': tramoSubida}),
      ).timeout(const Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error: $e'};
    }
  }
}
