import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../services/auth_service.dart';

class MovimientoService {
  // Constantes de tarifa (deben coincidir con config.py)
  static const double _precioTramo = 3.14;
  static const double _tarifaMinima = 800.0;
  static const int _umbralTramosMinimos = 255;

  static Future<List<Map<String, dynamic>>> obtenerMovimientos({int limite = 10}) async {
    final List<Map<String, dynamic>> movimientos = [];

    // Obtener recargas
    try {
      final recargasResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/recarga/historial'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 10));

      if (recargasResponse.statusCode == 200) {
        final recargasData = jsonDecode(recargasResponse.body);
        if (recargasData['exito'] == true) {
          for (final r in recargasData['recargas'] ?? []) {
            if (r['estado'] == 'aprobado') {
              movimientos.add({
                'tipo': 'recarga',
                'monto': (r['monto'] ?? 0).toDouble(),
                'fecha': r['timestamp'] ?? r['fecha_confirmacion'] ?? '',
                'descripcion': 'Recarga BipWay',
                'icono': 'add_circle',
                'color': 'verde',
              });
            }
          }
        }
      }
    } catch (e) {}

    // Obtener viajes
    try {
      final viajesResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/viaje/historial?limite=50'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 10));

      if (viajesResponse.statusCode == 200) {
        final viajesData = jsonDecode(viajesResponse.body);
        if (viajesData['exito'] == true) {
          for (final v in viajesData['viajes'] ?? []) {
            if (v['estado'] == 'completado') {
              // Calcular tarifa desde nodos_recorridos
              int nodos = v['nodos_recorridos'] ?? 1;
              if (nodos < 1) nodos = 1;
              double tarifaCalculada = nodos * _precioTramo;
              double tarifa = nodos >= _umbralTramosMinimos
                  ? tarifaCalculada
                  : (tarifaCalculada > _tarifaMinima ? tarifaCalculada : _tarifaMinima);

              movimientos.add({
                'tipo': 'viaje',
                'monto': tarifa,
                'fecha': v['fecha_hora_inicio'] ?? '',
                'descripcion': 'Viaje - Tramo ${v['tramo_subida']} → ${v['tramo_bajada'] ?? "?"}',
                'nodos': nodos,
                'icono': 'directions_bus',
                'color': 'rojo',
              });
            }
          }
        }
      }
    } catch (e) {}

    // Ordenar por fecha (mas reciente primero)
    movimientos.sort((a, b) {
      final fechaA = a['fecha'] ?? '';
      final fechaB = b['fecha'] ?? '';
      return fechaB.compareTo(fechaA);
    });

    if (movimientos.length > limite) {
      return movimientos.sublist(0, limite);
    }

    return movimientos;
  }

  static Future<List<Map<String, dynamic>>> obtenerTodosMovimientos({
    String? fechaInicio,
    String? fechaFin,
  }) async {
    return await obtenerMovimientos(limite: 1000);
  }
}
