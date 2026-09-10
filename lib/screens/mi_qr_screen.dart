import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/auth_service.dart';
import '../services/nfc_hce_pasajero_service.dart';
import '../services/qr_security.dart';

/// Pantalla del pasajero que genera QR y NFC con su RUT.
/// NFC se activa automáticamente al entrar — el pasajero solo pasa el teléfono.
class MiQrScreen extends StatefulWidget {
  const MiQrScreen({super.key});

  @override
  State<MiQrScreen> createState() => _MiQrScreenState();
}

class _MiQrScreenState extends State<MiQrScreen> {
  String _qrData = '';
  int _segundosRestantes = 30;
  Timer? _countdownTimer;
  bool _nfcActivo = false;

  @override
  void initState() {
    super.initState();
    _generarQr();
    _activarNfc();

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
    NfcHcePasajeroService.stopEmission();
    super.dispose();
  }

  void _generarQr() {
    final usuario = AuthService.usuario;
    if (usuario == null) return;

    final rut = usuario.rut;
    final qr = QrSecurity.generarQrFirmado(rut);
    setState(() => _qrData = qr);

    // Actualizar NFC con el mismo timestamp
    if (_nfcActivo) {
      NfcHcePasajeroService.startEmission(rutUsuario: rut);
    }
  }

  Future<void> _activarNfc() async {
    final usuario = AuthService.usuario;
    if (usuario == null) return;

    final ok = await NfcHcePasajeroService.startEmission(
      rutUsuario: usuario.rut,
    );
    if (mounted) {
      setState(() => _nfcActivo = ok);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = AuthService.usuario;
    final nombre = usuario?.nombre ?? 'Usuario';
    final rut = usuario?.rut ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi QR / NFC'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Info del usuario
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.blue[100],
                      child: Text(
                        nombre.isNotEmpty ? nombre[0].toUpperCase() : '?',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue[700]),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(nombre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(rut, style: TextStyle(color: Colors.grey[600])),
                        ],
                      ),
                    ),
                    // Estado NFC
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _nfcActivo ? Colors.green[100] : Colors.red[100],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _nfcActivo ? Icons.nfc : Icons.nfc_outlined,
                            size: 16,
                            color: _nfcActivo ? Colors.green : Colors.red,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _nfcActivo ? 'NFC' : 'Sin NFC',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _nfcActivo ? Colors.green[800] : Colors.red[800],
                            ),
                          ),
                        ],
                      ),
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
                      'El chofer escanea este código para registrar tu viaje',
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
            const SizedBox(height: 24),

            // NFC info (sin botón — siempre activo)
            Card(
              color: _nfcActivo ? Colors.green[50] : Colors.orange[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      _nfcActivo ? Icons.nfc : Icons.nfc_outlined,
                      size: 32,
                      color: _nfcActivo ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _nfcActivo ? 'NFC activo' : 'NFC no disponible',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _nfcActivo ? Colors.green[800] : Colors.orange[800],
                            ),
                          ),
                          Text(
                            _nfcActivo
                                ? 'Solo acerca tu teléfono al lector del bus para registrar tu viaje'
                                : 'Tu dispositivo no soporta NFC. Usa el QR para registrar viajes.',
                            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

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
                      'Subida: Muestra tu QR al chofer o acerca tu teléfono con NFC.\n'
                      'Bajada: Haz lo mismo al bajar. El sistema calcula la tarifa y descuenta de tu saldo.\n\n'
                      'NFC se activa automáticamente — no necesitas apretar ningún botón.',
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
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
