import 'dart:async';
import 'package:flutter/services.dart';

/// Servicio NFC para el frontend BipWay.
/// Usa MethodChannel nativo (Kotlin) en lugar de nfc_manager.
class NfcService {
  static const MethodChannel _channel = MethodChannel('cl.luciano.frontend/nfc_reader');
  static StreamController<String>? _tagStreamController;
  static bool _initialized = false;
  static bool _isAvailable = false;
  static bool _isEmulating = false;

  /// Inicializar el listener de eventos NFC
  static void _init() {
    if (_initialized) return;
    _initialized = true;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onTagRead') {
        final text = call.arguments as String;
        _tagStreamController?.add(text);
      }
    });
  }

  /// Stream de tags NFC leídos
  static Stream<String> get onTagRead {
    _tagStreamController ??= StreamController<String>.broadcast();
    return _tagStreamController!.stream;
  }

  static Future<bool> isNfcAvailable() async {
    try {
      _init();
      final result = await _channel.invokeMethod('checkNfcAvailable');
      _isAvailable = result == true;
      return _isAvailable;
    } catch (e) {
      _isAvailable = false;
      return false;
    }
  }

  static Future<Map<String, dynamic>?> readNfcTag() async {
    if (!_isAvailable) {
      final available = await isNfcAvailable();
      if (!available) return null;
    }

    _init();
    final completer = Completer<Map<String, dynamic>?>();

    final subscription = onTagRead.listen((text) {
      if (!completer.isCompleted) {
        completer.complete(_parseNfcData(text));
      }
    });

    try {
      await _channel.invokeMethod('startReading');

      final result = await completer.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          return null;
        },
      );

      await _channel.invokeMethod('stopReading');
      subscription.cancel();
      return result;
    } catch (e) {
      subscription.cancel();
      return null;
    }
  }

  static Future<void> startTagEmulation({
    required int busId,
    required String direccion,
    required String rutUsuario,
  }) async {
    if (!_isAvailable) return;

    try {
      _isEmulating = true;
      _init();
      await _channel.invokeMethod('startReading');

      await Future.delayed(const Duration(seconds: 30));

      if (_isEmulating) {
        stopSession();
      }
    } catch (e) {
      _isEmulating = false;
    }
  }

  static void stopSession() {
    try {
      _isEmulating = false;
      _channel.invokeMethod('stopReading');
    } catch (e) {}
  }

  static bool get isEmulating => _isEmulating;

  static Map<String, dynamic>? _parseNfcData(String data) {
    final partes = data.split('|');
    if (partes.length < 2) return null;

    try {
      final format = partes[0];

      if (format == 'BipWay') {
        final busId = int.tryParse(partes[1]) ?? 0;
        final direccion = partes.length > 2 ? partes[2] : 'IDA';
        final rutUsuario = partes.length > 3 ? partes[3] : '';

        return {
          'exito': true,
          'bus_id': busId,
          'direccion': direccion,
          'rut_usuario': rutUsuario,
          'formato': 'BipWay',
          'raw': data,
        };
      }

      if (partes[0].startsWith('B')) {
        final busId = int.tryParse(partes[0].replaceAll('B', '')) ?? 0;
        final rutaId = int.tryParse(partes[1]) ?? 0;
        final direccion = partes.length > 2 && partes[2] == 'I' ? 'IDA' : 'VUELTA';

        return {
          'exito': true,
          'bus_id': busId,
          'ruta_id': rutaId,
          'direccion': direccion,
          'formato': 'QR_COMPAT',
          'raw': data,
        };
      }

      return null;
    } catch (e) {
      return null;
    }
  }
}
