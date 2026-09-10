import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import 'auth_service.dart';

class AuditLocalService {
  static const String _auditKey = 'audit_transactions';
  static const String _syncedKey = 'audit_synced';
  static const int _maxAgeHours = 24;
  static const int _syncedRetentionDays = 7;

  static Future<void> registrarTransaccion({
    required String tipo,
    required String busId,
    required String passengerRut,
    required double amount,
    required String direction,
    required int tramoSubida,
    required int tramoBajada,
    required String tokenQr,
    Map<String, dynamic>? extras,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final transacciones = await _obtenerTransacciones();

    transacciones.add({
      'local_uuid': '${DateTime.now().millisecondsSinceEpoch}',
      'tipo': tipo,
      'bus_id': busId,
      'passenger_rut': passengerRut,
      'amount': amount,
      'direction': direction,
      'tramo_subida': tramoSubida,
      'tramo_bajada': tramoBajada,
      'token_qr': tokenQr,
      'timestamp': DateTime.now().toIso8601String(),
      'synced': false,
      'extras': extras ?? {},
    });

    await prefs.setString(_auditKey, jsonEncode(transacciones));
  }

  static Future<List<Map<String, dynamic>>> _obtenerTransacciones() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_auditKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list.cast<Map<String, dynamic>>();
  }

  static Future<List<Map<String, dynamic>>> getTransaccionesPendientes() async {
    final all = await _obtenerTransacciones();
    return all.where((t) => t['synced'] != true).toList();
  }

  static Future<List<Map<String, dynamic>>> getTransaccionesSincronizadas() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_syncedKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list.cast<Map<String, dynamic>>();
  }

  static Future<void> _guardarTransacciones(List<Map<String, dynamic>> transacciones) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_auditKey, jsonEncode(transacciones));
  }

  static Future<void> _guardarSincronizadas(List<Map<String, dynamic>> transacciones) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_syncedKey, jsonEncode(transacciones));
  }

  static Future<bool> syncConServidor() async {
    if (!AuthService.isLoggedIn) return false;

    final pendientes = await getTransaccionesPendientes();
    if (pendientes.isEmpty) return true;

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/tablet/audit/sync'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'transacciones': pendientes}),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          final todas = await _obtenerTransacciones();
          final sincronizadas = await getTransaccionesSincronizadas();

          for (final p in pendientes) {
            p['synced'] = true;
            p['synced_at'] = DateTime.now().toIso8601String();
            sincronizadas.add(p);
          }

          final noSynced = todas.where((t) => t['synced'] != true).toList();
          await _guardarTransacciones(noSynced);
          await _guardarSincronizadas(sincronizadas);

          return true;
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<Map<String, dynamic>> verificarConServidor() async {
    if (!AuthService.isLoggedIn) {
      return {'exito': false, 'mensaje': 'No autenticado'};
    }

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/tablet/audit/verify'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'exito': false, 'mensaje': 'Error del servidor'};
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexion: $e'};
    }
  }

  static Future<void> limpiarAntiguos() async {
    final todas = await _obtenerTransacciones();
    final ahora = DateTime.now();
    final filtradas = todas.where((t) {
      final timestamp = DateTime.parse(t['timestamp']);
      return ahora.difference(timestamp).inHours < _maxAgeHours;
    }).toList();
    await _guardarTransacciones(filtradas);

    final sincronizadas = await getTransaccionesSincronizadas();
    final filtradasSync = sincronizadas.where((t) {
      final timestamp = DateTime.parse(t['synced_at'] ?? t['timestamp']);
      return ahora.difference(timestamp).inDays < _syncedRetentionDays;
    }).toList();
    await _guardarSincronizadas(filtradasSync);
  }

  static Future<String> exportarCsv() async {
    final todas = await _obtenerTransacciones();
    final sincronizadas = await getTransaccionesSincronizadas();
    final all = [...todas, ...sincronizadas];

    final buffer = StringBuffer();
    buffer.writeln('local_uuid,tipo,bus_id,passenger_rut,amount,direction,tramo_subida,tramo_bajada,token_qr,timestamp,synced');

    for (final t in all) {
      buffer.writeln([
        t['local_uuid'],
        t['tipo'],
        t['bus_id'],
        t['passenger_rut'],
        t['amount'],
        t['direction'],
        t['tramo_subida'],
        t['tramo_bajada'],
        t['token_qr'],
        t['timestamp'],
        t['synced'] ?? false,
      ].join(','));
    }

    return buffer.toString();
  }

  static Future<String> exportarJson() async {
    final todas = await _obtenerTransacciones();
    final sincronizadas = await getTransaccionesSincronizadas();
    return jsonEncode({
      'pendientes': todas,
      'sincronizadas': sincronizadas,
      'exportado_en': DateTime.now().toIso8601String(),
    });
  }

  static Future<int> contarPendientes() async {
    final pendientes = await getTransaccionesPendientes();
    return pendientes.length;
  }

  static Future<Map<String, dynamic>> obtenerEstadisticas() async {
    final todas = await _obtenerTransacciones();
    final sincronizadas = await getTransaccionesSincronizadas();
    return {
      'pendientes': todas.where((t) => t['synced'] != true).length,
      'sincronizadas': sincronizadas.length,
      'total': todas.length + sincronizadas.length,
    };
  }
}
