import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/auth_service.dart';
// NFC oculto temporalmente — reactivar cuando se implemente bien
// import '../services/nfc_hce_pasajero_service.dart';
import '../services/qr_security.dart';
import '../services/scan_notification_service.dart';

/// Pantalla del pasajero que genera su QR de viaje.
class MiQrScreen extends StatefulWidget {
  const MiQrScreen({super.key});

  @override
  State<MiQrScreen> createState() => _MiQrScreenState();
}

class _MiQrScreenState extends State<MiQrScreen> {
  String _qrData = '';
  int _segundosRestantes = 30;
  Timer? _countdownTimer;
  Timer? _scanPollTimer;

  @override
  void initState() {
    super.initState();
    _generarQr();
    // NFC oculto temporalmente — reactivar cuando se implemente bien
    // _activarNfc();
    _iniciarScanPolling();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _segundosRestantes--;
        if (_segundosRestantes <= 0) {
          _generarQr();
          _segundosRestantes = 30;
        }
      });
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _scanPollTimer?.cancel();
    // NFC oculto temporalmente — reactivar cuando se implemente bien
    // NfcHcePasajeroService.stopEmission();
    super.dispose();
  }

  /// Polling cada 2 segundos para verificar si el QR fue escaneado
  void _iniciarScanPolling() {
    _scanPollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (!mounted) return;
      final usuario = AuthService.usuario;
      if (usuario == null || usuario.userId == null) return;

      final escaneado = await ScanNotificationService.verificarEscaneo(usuario.userId!);
      if (escaneado && mounted) {
        _notificarEscaneoExitoso();
      }
    });
  }

  /// Vibración + sonido cuando el QR fue escaneado exitosamente
  void _notificarEscaneoExitoso() {
    // Vibración doble via HapticFeedback
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 150), () {
      HapticFeedback.mediumImpact();
    });

    // Feedback visual
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('¡Escaneo exitoso! Tu viaje fue registrado.'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'OK',
            textColor: Colors.white,
            onPressed: () {},
          ),
        ),
      );
    }
  }

  void _generarQr() {
    final usuario = AuthService.usuario;
    if (usuario == null || usuario.userId == null) return;

    final userId = usuario.userId!;
    final qr = QrSecurity.generarQrFirmado(userId);
    setState(() => _qrData = qr);

    // NFC oculto temporalmente — reactivar cuando se implemente bien
    // if (_nfcActivo) {
    //   NfcHcePasajeroService.startEmission(userId: userId);
    // }
  }

  // NFC oculto temporalmente — reactivar cuando se implemente bien
  // Future<void> _activarNfc() async {
  //   final usuario = AuthService.usuario;
  //   if (usuario == null || usuario.userId == null) return;
  //
  //   final ok = await NfcHcePasajeroService.startEmission(
  //     userId: usuario.userId!,
  //   );
  //   if (mounted) {
  //     setState(() => _nfcActivo = ok);
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi QR'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Instrucciones
            Card(
              color: Colors.grey[100],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.grey[600]),
                        const SizedBox(width: 8),
                        Text('Cómo funciona', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700])),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Subida: Acerca tu QR a la cámara del Validador (tablet) al subir al bus.\n'
                      'Bajada: Haz lo mismo al bajar. El sistema calcula la tarifa y descuenta de tu saldo.',
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // QR
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text(
                      'Tu código QR',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'El Validador escanea este código con su cámara para registrar tu viaje',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.timer, size: 16, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text(
                          'Se renueva en $_segundosRestantes segundos',
                          style: TextStyle(
                            fontSize: 14,
                            color: _segundosRestantes <= 5 ? Colors.red : Colors.grey[500],
                            fontWeight: _segundosRestantes <= 5 ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: _segundosRestantes / 30,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _segundosRestantes <= 5 ? Colors.red : Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_qrData.isNotEmpty)
                      QrImageView(
                        data: _qrData,
                        version: QrVersions.auto,
                        size: 250,
                      ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _qrData,
                        style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
