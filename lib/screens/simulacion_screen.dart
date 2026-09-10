import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/nfc_hce_pasajero_service.dart';
import '../services/qr_security.dart';
import '../services/auth_service.dart';

/// Pantalla de simulación con 2 QRs + 2 NFCs de prueba independientes.
/// Cada pestaña genera QR y NFC con datos distintos (subida/bajada).
class SimulacionScreen extends StatefulWidget {
  const SimulacionScreen({super.key});

  @override
  State<SimulacionScreen> createState() => _SimulacionScreenState();
}

class _SimulacionScreenState extends State<SimulacionScreen> {
  int _selectedTab = 0;

  // Subida
  int _nodoSubida = 1;
  String _qrSubida = '';
  int _segSubida = 30;
  Timer? _timerSubida;
  bool _nfcSubidaActivo = false;

  // Bajada
  int _nodoBajada = 400;
  String _qrBajada = '';
  int _segBajada = 30;
  Timer? _timerBajada;
  bool _nfcBajadaActivo = false;

  final _random = Random();

  @override
  void initState() {
    super.initState();
    _generarQrSubida();
    _generarQrBajada();

    _timerSubida = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _segSubida--;
        if (_segSubida <= 0) {
          _generarQrSubida();
          _segSubida = 30;
        }
      });
    });

    _timerBajada = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _segBajada--;
        if (_segBajada <= 0) {
          _generarQrBajada();
          _segBajada = 30;
        }
      });
    });

    // Activar NFC de subida por defecto (pestaña activa)
    _activarNfcActual();
  }

  @override
  void dispose() {
    _timerSubida?.cancel();
    _timerBajada?.cancel();
    NfcHcePasajeroService.stopEmission();
    super.dispose();
  }

  void _generarQrSubida() {
    _nodoSubida = _random.nextInt(500) + 1;
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final datos = 'B1|1|I|T$timestamp|N$_nodoSubida';
    final firma = QrSecurity.firmar(datos);
    final qr = '$datos|$firma';
    setState(() => _qrSubida = qr);

    // Actualizar NFC si está activo
    if (_nfcSubidaActivo) {
      _emitirNfc(qr);
    }
  }

  void _generarQrBajada() {
    final minBajada = _nodoSubida + 1;
    _nodoBajada = minBajada + _random.nextInt(1529 - minBajada);
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final datos = 'B1|1|I|T$timestamp|N$_nodoBajada';
    final firma = QrSecurity.firmar(datos);
    final qr = '$datos|$firma';
    setState(() => _qrBajada = qr);

    // Actualizar NFC si está activo
    if (_nfcBajadaActivo) {
      _emitirNfc(qr);
    }
  }

  Future<void> _emitirNfc(String qrData) async {
    // El NFC emite los mismos datos que el QR
    await NfcHcePasajeroService.startEmissionRaw(data: qrData);
  }

  Future<void> _activarNfcActual() async {
    // Activar NFC según la pestaña activa
    if (_selectedTab == 0) {
      setState(() {
        _nfcSubidaActivo = true;
        _nfcBajadaActivo = false;
      });
      await _emitirNfc(_qrSubida);
    } else {
      setState(() {
        _nfcSubidaActivo = false;
        _nfcBajadaActivo = true;
      });
      await _emitirNfc(_qrBajada);
    }
  }

  Future<void> _toggleNfcSubida() async {
    if (_nfcSubidaActivo) {
      await NfcHcePasajeroService.stopEmission();
      setState(() => _nfcSubidaActivo = false);
    } else {
      // Desactivar bajada si estaba activo
      if (_nfcBajadaActivo) {
        await NfcHcePasajeroService.stopEmission();
        setState(() => _nfcBajadaActivo = false);
      }
      setState(() => _nfcSubidaActivo = true);
      await _emitirNfc(_qrSubida);
    }
  }

  Future<void> _toggleNfcBajada() async {
    if (_nfcBajadaActivo) {
      await NfcHcePasajeroService.stopEmission();
      setState(() => _nfcBajadaActivo = false);
    } else {
      // Desactivar subida si estaba activo
      if (_nfcSubidaActivo) {
        await NfcHcePasajeroService.stopEmission();
        setState(() => _nfcSubidaActivo = false);
      }
      setState(() => _nfcBajadaActivo = true);
      await _emitirNfc(_qrBajada);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulación de Cobro'),
      ),
      body: Column(
        children: [
          // Tabs
          Container(
            color: Colors.grey[100],
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _selectedTab = 0);
                      _activarNfcActual();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: _selectedTab == 0 ? Colors.green : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.login, color: _selectedTab == 0 ? Colors.green : Colors.grey, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            'Subida (Nodo $_nodoSubida)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _selectedTab == 0 ? Colors.green : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _selectedTab = 1);
                      _activarNfcActual();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: _selectedTab == 1 ? Colors.orange : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.logout, color: _selectedTab == 1 ? Colors.orange : Colors.grey, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            'Bajada (Nodo $_nodoBajada)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _selectedTab == 1 ? Colors.orange : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Contenido
          Expanded(
            child: _selectedTab == 0
                ? _buildQrView(
                    titulo: 'QR + NFC de Subida',
                    nodo: _nodoSubida,
                    descripcion: 'El chofer lee este QR o NFC para registrar la subida.',
                    color: Colors.green,
                    qrData: _qrSubida,
                    segundos: _segSubida,
                    nfcActivo: _nfcSubidaActivo,
                    onToggleNfc: _toggleNfcSubida,
                  )
                : _buildQrView(
                    titulo: 'QR + NFC de Bajada',
                    nodo: _nodoBajada,
                    descripcion: 'El chofer lee este QR o NFC para registrar la bajada y cobrar.',
                    color: Colors.orange,
                    qrData: _qrBajada,
                    segundos: _segBajada,
                    nfcActivo: _nfcBajadaActivo,
                    onToggleNfc: _toggleNfcBajada,
                    extraInfo: 'Recorrido: Nodo $_nodoSubida → Nodo $_nodoBajada (${_nodoBajada - _nodoSubida} nodos)',
                    tarifaEstimada: (_nodoBajada - _nodoSubida) * 3.14,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrView({
    required String titulo,
    required int nodo,
    required String descripcion,
    required MaterialColor color,
    required String qrData,
    required int segundos,
    required bool nfcActivo,
    required VoidCallback onToggleNfc,
    String? extraInfo,
    double? tarifaEstimada,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Info
          Card(
            color: color[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.qr_code_2, size: 48, color: color),
                  const SizedBox(height: 8),
                  Text(
                    '$titulo — Nodo $nodo',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color[800]),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    descripcion,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  if (extraInfo != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: color[100],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        extraInfo,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color[800]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // QR
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.timer, size: 16, color: Colors.grey[500]),
                      const SizedBox(width: 4),
                      Text(
                        'Se renueva en $segundos segundos',
                        style: TextStyle(
                          fontSize: 14,
                          color: segundos <= 5 ? Colors.red : Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: segundos / 30,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(
                      segundos <= 5 ? Colors.red : color,
                    ),
                  ),
                  const SizedBox(height: 16),
                  QrImageView(data: qrData, version: QrVersions.auto, size: 200),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(qrData, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // NFC toggle
          Card(
            color: nfcActivo ? Colors.green[50] : Colors.grey[100],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    nfcActivo ? Icons.nfc : Icons.nfc_outlined,
                    size: 32,
                    color: nfcActivo ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nfcActivo ? 'NFC activo' : 'NFC inactivo',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: nfcActivo ? Colors.green[800] : Colors.grey[600],
                          ),
                        ),
                        Text(
                          nfcActivo
                              ? 'Acerca tu teléfono al lector ACR122U'
                              : 'Activa NFC para probar con el lector',
                          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: nfcActivo,
                    onChanged: (_) => onToggleNfc(),
                    activeColor: Colors.green,
                  ),
                ],
              ),
            ),
          ),

          // Tarifa estimada
          if (tarifaEstimada != null) ...[
            const SizedBox(height: 16),
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tarifa estimada: ${_nodoBajada - _nodoSubida} nodos × \$3.14 = \$${tarifaEstimada.toStringAsFixed(0)}',
                        style: TextStyle(fontSize: 13, color: Colors.blue[700]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
