import 'dart:async';
import 'package:flutter/services.dart';

/// Servicio Flutter para controlar la emisión NFC HCE del pasajero.
/// El pasajero emite datos por NFC para que el validador lo lea.
class NfcHcePasajeroService {
  static const MethodChannel _channel = MethodChannel('cl.luciano.frontend/nfc_hce_pasajero');

  /// Activa la emisión NFC con el RUT del usuario.
  static Future<bool> startEmission({required String rutUsuario}) async {
    try {
      final result = await _channel.invokeMethod('startHce', {
        'rutUsuario': rutUsuario,
      });
      return result == true;
    } catch (e) {
      return false;
    }
  }

  /// Activa la emisión NFC con datos arbitrarios (para simulación).
  static Future<bool> startEmissionRaw({required String data}) async {
    try {
      final result = await _channel.invokeMethod('startHceRaw', {
        'data': data,
      });
      return result == true;
    } catch (e) {
      return false;
    }
  }

  /// Detiene la emisión NFC.
  static Future<bool> stopEmission() async {
    try {
      final result = await _channel.invokeMethod('stopHce');
      return result == true;
    } catch (e) {
      return false;
    }
  }

  /// Verifica si el dispositivo está emitiendo actualmente.
  static Future<bool> isEmulating() async {
    try {
      final result = await _channel.invokeMethod('isEmulating');
      return result == true;
    } catch (e) {
      return false;
    }
  }
}
