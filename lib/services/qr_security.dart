import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../config/api_config.dart';

/// Firma y verificación HMAC-SHA256 para QRs de BipWay.
class QrSecurity {
  /// Genera firma HMAC-SHA256 para datos del QR.
  static String firmar(String datos) {
    final hmacSha256 = Hmac(sha256, utf8.encode(ApiConfig.qrHmacSecret));
    return hmacSha256.convert(utf8.encode(datos)).toString();
  }

  /// Verifica que la firma del QR sea válida.
  static bool verificar(String datos, String firma) {
    return firmar(datos) == firma;
  }

  /// Genera QR con firma HMAC-SHA256.
  /// Formato: "BipWay|{user_id}|T{timestamp_iso8601}|{firma}"
  static String generarQrFirmado(int userId) {
    final timestamp = DateTime.now().toUtc().toIso8601String();
    final datos = 'BipWay|$userId|T$timestamp';
    final firma = firmar(datos);
    return '$datos|$firma';
  }

  /// Extrae el user_id de un QR (firmado o legacy).
  static int? extraerUserId(String qrData) {
    final partes = qrData.split('|');
    if (partes.length >= 2 && partes[0] == 'BipWay') {
      return int.tryParse(partes[1]);
    }
    return null;
  }

  /// Extrae el timestamp de un QR (firmado o legacy).
  static String? extraerTimestamp(String qrData) {
    final partes = qrData.split('|');
    for (final parte in partes) {
      if (parte.startsWith('T')) {
        return parte.substring(1);
      }
    }
    return null;
  }

  /// Verifica si un QR ha expirado.
  static bool estaExpirado(String qrData) {
    final timestampStr = extraerTimestamp(qrData);
    if (timestampStr == null) return true;
    try {
      final timestamp = DateTime.parse(timestampStr).toUtc();
      final ahora = DateTime.now().toUtc();
      return ahora.difference(timestamp).inSeconds > ApiConfig.qrExpirationSeconds;
    } catch (e) {
      return true;
    }
  }
}
