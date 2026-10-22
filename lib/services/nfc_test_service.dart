import 'dart:async';
import 'package:flutter/services.dart';

/// Servicio de prueba NFC para el frontend BipWay.
/// Usa MethodChannel nativo (Kotlin) en lugar de nfc_manager.
class NfcTestService {
  static const MethodChannel _channel = MethodChannel('cl.luciano.frontend/nfc_reader');
  static StreamController<String>? _tagStreamController;
  static bool _initialized = false;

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

  static Stream<String> get onTagRead {
    _tagStreamController ??= StreamController<String>.broadcast();
    return _tagStreamController!.stream;
  }

  static Future<bool> isNfcAvailable() async {
    try {
      _init();
      final result = await _channel.invokeMethod('checkNfcAvailable');
      return result == true;
    } catch (e) {
      return false;
    }
  }

  static Future<NfcTestResult> readNfcTag() async {
    final disponible = await isNfcAvailable();
    if (!disponible) {
      return NfcTestResult(
        exito: false,
        mensaje: 'NFC no disponible en este dispositivo',
      );
    }

    _init();
    final completer = Completer<NfcTestResult>();

    final subscription = onTagRead.listen((text) {
      if (!completer.isCompleted) {
        completer.complete(_parseTagFromText(text));
      }
    });

    try {
      await _channel.invokeMethod('startReading');

      final result = await completer.future.timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          return NfcTestResult(
            exito: false,
            mensaje: 'Tiempo de espera agotado. Acerca un tag NFC al telefono.',
          );
        },
      );

      await _channel.invokeMethod('stopReading');
      subscription.cancel();
      return result;
    } catch (e) {
      subscription.cancel();
      return NfcTestResult(
        exito: false,
        mensaje: 'Error al iniciar lector NFC: $e',
      );
    }
  }

  static NfcTestResult _parseTagFromText(String text) {
    final result = <String, dynamic>{
      'text': text,
      'is_ndef': true,
    };

    final bipwayData = _tryParseBipWay(text);
    if (bipwayData != null) {
      result['bipway_data'] = bipwayData;
    }

    return NfcTestResult(
      exito: true,
      mensaje: 'Tag NFC leído: $text',
      parsedData: result,
      rawData: text,
      isBipWay: bipwayData != null,
    );
  }

  static Map<String, dynamic>? _tryParseBipWay(String text) {
    if (text.startsWith('BipWay|')) {
      final parts = text.split('|');
      if (parts.length >= 2) {
        return {
          'formato': 'BipWay',
          'bus_id': int.tryParse(parts[1]),
          'direccion': parts.length > 3 ? parts[3] : 'IDA',
          'raw': text,
        };
      }
    }

    if (text.startsWith('B') && text.contains('|')) {
      final parts = text.split('|');
      if (parts.length >= 2) {
        return {
          'formato': 'QR_COMPAT',
          'bus_id': int.tryParse(parts[0].replaceAll('B', '')),
          'ruta_id': int.tryParse(parts[1]),
          'direccion': parts.length > 2 && parts[2] == 'I' ? 'IDA' : 'VUELTA',
          'raw': text,
        };
      }
    }

    return null;
  }

  static void stopSession() {
    try {
      _channel.invokeMethod('stopReading');
    } catch (_) {}
  }
}

class NfcTestResult {
  final bool exito;
  final String mensaje;
  final Map<String, dynamic>? parsedData;
  final String? rawData;
  final bool isBipWay;

  NfcTestResult({
    required this.exito,
    required this.mensaje,
    this.parsedData,
    this.rawData,
    this.isBipWay = false,
  });

  @override
  String toString() => 'NfcTestResult(exito: $exito, mensaje: $mensaje)';
}
