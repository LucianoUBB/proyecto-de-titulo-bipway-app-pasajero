import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'api_client.dart';

class MovimientoService {

  static Future<List<Map<String, dynamic>>> obtenerMovimientos({int limite = 10}) async {
    final List<Map<String, dynamic>> movimientos = [];

    // Obtener recargas
    try {
      final recargasResponse = await ApiClient.get('/api/recarga/historial');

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
    } catch (e) {
      // Tolerado: si fallan las recargas igual se muestran los viajes
      debugPrint('Error al obtener recargas: $e');
    }

    // Obtener viajes
    try {
      final viajesResponse = await ApiClient.get('/api/viaje/historial?limite=50');

      if (viajesResponse.statusCode == 200) {
        final viajesData = jsonDecode(viajesResponse.body);
        if (viajesData['exito'] == true) {
          for (final v in viajesData['viajes'] ?? []) {
            if (v['estado'] == 'completado') {
              // Usar tarifa calculada por el backend (precio diferenciado)
              final double tarifa = (v['tarifa'] ?? 800.0).toDouble();
              final int nodos = v['nodos_recorridos'] ?? 1;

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
    } catch (e) {
      // Tolerado: si fallan los viajes igual se muestran las recargas
      debugPrint('Error al obtener viajes: $e');
    }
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

  static Future<List<Map<String, dynamic>>> obtenerTodosMovimientos() async {
    return obtenerMovimientos(limite: 1000);
  }
}
