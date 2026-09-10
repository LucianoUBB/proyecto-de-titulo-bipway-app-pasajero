import 'dart:async';
import 'dart:convert';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';

class NfcTestService {
  static Future<bool> isNfcAvailable() async {
    try {
      final availability = await NfcManager.instance.checkAvailability();
      return availability == NfcAvailability.enabled;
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

    final completer = Completer<NfcTestResult>();

    try {
      NfcManager.instance.startSession(
        pollingOptions: {NfcPollingOption.iso14443, NfcPollingOption.iso15693},
        onDiscovered: (NfcTag tag) async {
          try {
            final result = _parseTagComplete(tag);
            await NfcManager.instance.stopSession();
            if (!completer.isCompleted) {
              completer.complete(result);
            }
          } catch (e) {
            await NfcManager.instance.stopSession();
            if (!completer.isCompleted) {
              completer.complete(NfcTestResult(
                exito: false,
                mensaje: 'Error al parsear tag: $e',
              ));
            }
          }
        },
      );

      return await completer.future.timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          NfcManager.instance.stopSession();
          return NfcTestResult(
            exito: false,
            mensaje: 'Tiempo de espera agotado. Acerca un tag NFC al telefono.',
          );
        },
      );
    } catch (e) {
      return NfcTestResult(
        exito: false,
        mensaje: 'Error al iniciar lector NFC: $e',
      );
    }
  }

  static NfcTestResult _parseTagComplete(NfcTag tag) {
    final result = <String, dynamic>{
      'is_ndef': false,
      'is_writable': false,
      'records': <Map<String, dynamic>>[],
    };

    final ndef = NdefAndroid.from(tag);
    if (ndef != null) {
      result['is_ndef'] = true;
      result['is_writable'] = ndef.isWritable;
      result['max_size'] = ndef.maxSize;

      final cachedMessage = ndef.cachedNdefMessage;
      if (cachedMessage != null) {
        for (var i = 0; i < cachedMessage.records.length; i++) {
          final record = cachedMessage.records[i];
          final recordData = <String, dynamic>{
            'index': i,
            'type': record.type.toString(),
            'type_name_format': record.typeNameFormat.toString(),
          };

          try {
            final payload = record.payload;
            if (payload.isNotEmpty && payload[0] == 0x02) {
              final languageCodeLength = payload[0] & 0x3F;
              final text = utf8.decode(
                payload.sublist(2 + languageCodeLength),
              );
              recordData['text'] = text;
              recordData['language'] = utf8.decode(
                payload.sublist(2, 2 + languageCodeLength),
              );
            } else if (payload.isNotEmpty && payload[0] == 0xD1) {
              recordData['text'] = utf8.decode(payload);
            } else {
              recordData['raw_hex'] = payload
                  .map((b) => b.toRadixString(16).padLeft(2, '0'))
                  .join(' ');
            }
          } catch (e) {
            recordData['decode_error'] = e.toString();
          }

          result['records'].add(recordData);
        }
      }
    }

    final bipwayData = _tryParseBipWay(result);
    if (bipwayData != null) {
      result['bipway_data'] = bipwayData;
    }

    return NfcTestResult(
      exito: true,
      mensaje: ndef != null
          ? 'Tag NFC leido correctamente (${result['records'].length} registros)'
          : 'Tag NFC detectado (sin datos NDEF)',
      parsedData: result,
      rawData: result.toString(),
      isBipWay: bipwayData != null,
    );
  }

  static Map<String, dynamic>? _tryParseBipWay(Map<String, dynamic> tagData) {
    final records = tagData['records'] as List<dynamic>?;
    if (records == null || records.isEmpty) return null;

    for (final record in records) {
      final text = record['text'] as String?;
      if (text == null) continue;

      if (text.startsWith('BipWay|')) {
        final parts = text.split('|');
        if (parts.length >= 3) {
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
    }

    return null;
  }

  static void stopSession() {
    try {
      NfcManager.instance.stopSession();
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
