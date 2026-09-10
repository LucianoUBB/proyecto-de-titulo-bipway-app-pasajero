import 'dart:async';
import 'dart:convert';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';

class NfcService {
  static bool _isAvailable = false;
  static bool _isEmulating = false;

  static Future<bool> isNfcAvailable() async {
    try {
      final availability = await NfcManager.instance.checkAvailability();
      _isAvailable = availability == NfcAvailability.enabled;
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

    final completer = Completer<Map<String, dynamic>?>();

    try {
      NfcManager.instance.startSession(
        pollingOptions: {NfcPollingOption.iso14443, NfcPollingOption.iso15693},
        onDiscovered: (NfcTag tag) async {
          try {
            final result = _parseNfcTag(tag);
            await NfcManager.instance.stopSession();
            completer.complete(result);
          } catch (e) {
            await NfcManager.instance.stopSession();
            completer.complete(null);
          }
        },
      );

      return await completer.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          NfcManager.instance.stopSession();
          return null;
        },
      );
    } catch (e) {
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

      NfcManager.instance.startSession(
        pollingOptions: {NfcPollingOption.iso14443},
        onDiscovered: (NfcTag tag) async {},
      );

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
      NfcManager.instance.stopSession();
    } catch (e) {}
  }

  static bool get isEmulating => _isEmulating;

  static Map<String, dynamic>? _parseNfcTag(NfcTag tag) {
    try {
      final ndef = NdefAndroid.from(tag);
      if (ndef == null) return null;

      final cachedMessage = ndef.cachedNdefMessage;
      if (cachedMessage == null || cachedMessage.records.isEmpty) return null;

      final record = cachedMessage.records.first;
      final payload = record.payload;

      String text;
      if (payload.isNotEmpty && payload[0] == 0x02) {
        text = utf8.decode(payload.sublist(3));
      } else {
        text = utf8.decode(payload);
      }

      return _parseNfcData(text);
    } catch (e) {
      return null;
    }
  }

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
