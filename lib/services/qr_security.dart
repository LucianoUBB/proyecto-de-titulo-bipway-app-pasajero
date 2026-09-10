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
  /// Formato: "BipWay|{rut}|T{timestamp}|{firma}"
  static String generarQrFirmado(String rut) {
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final datos = 'BipWay|$rut|T$timestamp';
    final firma = firmar(datos);
    return '$datos|$firma';
  }

  /// Extrae el RUT de un QR (firmado o legacy).
  static String? extraerRut(String qrData) {
    final partes = qrData.split('|');
    if (partes.length >= 2 && partes[0] == 'BipWay') {
      return partes[1];
    }
    return null;
  }

  /// Extrae el timestamp de un QR (firmado o legacy).
  static int? extraerTimestamp(String qrData) {
    final partes = qrData.split('|');
    for (final parte in partes) {
      if (parte.startsWith('T')) {
        return int.tryParse(parte.substring(1));
      }
    }
    return null;
  }

  /// Verifica si un QR ha expirado.
  static bool estaExpirado(String qrData) {
    final timestamp = extraerTimestamp(qrData);
    if (timestamp == null) return true;
    final ahora = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return (ahora - timestamp) > ApiConfig.qrExpirationSeconds;
  }
}
