import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class TabletService {
  static String _direccionActual = 'IDA';
  static bool _choferSelecciono = false;
  static bool _jornadaActiva = false;
  static String _choferRut = '';
  static String _busId = '';

  static String get direccionActual => _direccionActual;
  static bool get jornadaActiva => _jornadaActiva;
  static bool get autoDetectActivo => !_choferSelecciono;

  static Future<List<Map<String, dynamic>>> obtenerBuses() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/tablet/buses'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          return List<Map<String, dynamic>>.from(data['buses'] ?? []);
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static String generarQrComprimido({
    required int busId,
    required int rutaId,
    required String direccion,
  }) {
    final dirChar = direccion == 'IDA' ? 'I' : 'V';
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return 'B$busId|$rutaId|$dirChar|T$timestamp';
  }

  static Map<String, dynamic>? parsearQrComprimido(String token) {
    final partes = token.split('|');
    if (partes.length < 4) return null;

    try {
      final busId = int.parse(partes[0].replaceAll('B', ''));
      final rutaId = int.parse(partes[1]);
      final direccion = partes[2] == 'I' ? 'IDA' : 'VUELTA';
      final timestamp = int.parse(partes[3].replaceAll('T', ''));

      return {
        'bus_id': busId,
        'ruta_id': rutaId,
        'direccion': direccion,
        'timestamp': timestamp,
      };
    } catch (e) {
      return null;
    }
  }

  static String detectarDireccion(int tramoActual) {
    if (_choferSelecciono) {
      return _direccionActual;
    }
    _direccionActual = tramoActual <= 765 ? 'IDA' : 'VUELTA';
    return _direccionActual;
  }

  static int calcularTramos(int tramoSubida, int tramoBajada) {
    if (_direccionActual == 'IDA') {
      return tramoBajada - tramoSubida;
    } else {
      return tramoSubida - tramoBajada;
    }
  }

  static void seleccionarDireccion(String direccion) {
    if (direccion == 'IDA' || direccion == 'VUELTA') {
      _direccionActual = direccion;
      _choferSelecciono = true;
    }
  }

  static void activarAutoDetect() {
    _choferSelecciono = false;
  }

  static void desactivarAutoDetect() {
    _choferSelecciono = true;
  }

  static Future<Map<String, dynamic>> iniciarJornada({
    required int busId,
    required String direccion,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/tablet/iniciar-jornada'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'bus_id': busId,
          'direccion': direccion,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          _jornadaActiva = true;
          _choferRut = AuthService.usuario?.rut ?? '';
          _busId = busId.toString();
          _direccionActual = direccion;
          _choferSelecciono = true;
        }
        return data;
      }
      throw Exception('Error del servidor');
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexion: $e'};
    }
  }

  static Future<Map<String, dynamic>> cerrarJornada() async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/tablet/cerrar-jornada'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          _jornadaActiva = false;
          _choferRut = '';
          _busId = '';
          _direccionActual = 'IDA';
          _choferSelecciono = false;
        }
        return data;
      }
      throw Exception('Error del servidor');
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexion: $e'};
    }
  }

  static Future<Map<String, dynamic>> cambiarDireccion(String direccion) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/tablet/direccion'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'direccion': direccion}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          _direccionActual = direccion;
          _choferSelecciono = true;
        }
        return data;
      }
      throw Exception('Error del servidor');
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexion: $e'};
    }
  }

  static Future<Map<String, dynamic>> toggleAutoDetect(bool activar) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/tablet/auto-detect'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'activar': activar}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          if (activar) {
            _choferSelecciono = false;
          } else {
            _choferSelecciono = true;
          }
        }
        return data;
      }
      throw Exception('Error del servidor');
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexion: $e'};
    }
  }

  static Future<Map<String, dynamic>> detectarDireccionServer(int tramo) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/tablet/detectar'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'tramo': tramo}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      throw Exception('Error del servidor');
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexion: $e'};
    }
  }
}
