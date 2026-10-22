import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
// NFC oculto temporalmente — reactivar cuando se implemente bien
// import '../services/nfc_hce_pasajero_service.dart';
import '../services/qr_security.dart';
// import '../services/auth_service.dart';

/// Precio por nodo en modo simulación (precio plano = PRECIO_NODO_ABIERTO)
const double _kPrecioSimulacion = 58.18;

/// Pantalla de simulación con 2 QRs de prueba independientes (subida/bajada).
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

  // Bajada
  int _nodoBajada = 400;
  String _qrBajada = '';
  int _segBajada = 30;
  Timer? _timerBajada;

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
  }

  @override
  void dispose() {
    _timerSubida?.cancel();
    _timerBajada?.cancel();
    // NFC oculto temporalmente — reactivar cuando se implemente bien
    // NfcHcePasajeroService.stopEmission();
    super.dispose();
  }

  void _generarQrSubida() {
    _nodoSubida = _random.nextInt(180) + 1;
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final datos = 'B1|1|I|T$timestamp|N$_nodoSubida';
    final firma = QrSecurity.firmar(datos);
    final qr = '$datos|$firma';
    setState(() => _qrSubida = qr);

    // NFC oculto temporalmente — reactivar cuando se implemente bien
    // if (_nfcSubidaActivo) {
    //   _emitirNfc(qr);
    // }
  }

  void _generarQrBajada() {
    final minBajada = _nodoSubida + 1;
    _nodoBajada = minBajada + _random.nextInt(180 - minBajada);
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final datos = 'B1|1|I|T$timestamp|N$_nodoBajada';
    final firma = QrSecurity.firmar(datos);
    final qr = '$datos|$firma';
    setState(() => _qrBajada = qr);

    // NFC oculto temporalmente — reactivar cuando se implemente bien
    // if (_nfcBajadaActivo) {
    //   _emitirNfc(qr);
    // }
  }

  // NFC oculto temporalmente — reactivar cuando se implemente bien
  // Future<void> _emitirNfc(String qrData) async {
  //   await NfcHcePasajeroService.startEmissionRaw(data: qrData);
  // }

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
                    titulo: 'QR de Subida',
                    nodo: _nodoSubida,
                    descripcion: 'Pasa este QR por la cámara del Validador para registrar la subida.',
                    color: Colors.green,
                    qrData: _qrSubida,
                    segundos: _segSubida,
                  )
                : _buildQrView(
                    titulo: 'QR de Bajada',
                    nodo: _nodoBajada,
                    descripcion: 'Pasa este QR por la cámara del Validador para registrar la bajada y cobrar.',
                    color: Colors.orange,
                    qrData: _qrBajada,
                    segundos: _segBajada,
                    extraInfo: 'Recorrido: Nodo $_nodoSubida → Nodo $_nodoBajada (${_nodoBajada - _nodoSubida} nodos)',
                    tarifaEstimada: (_nodoBajada - _nodoSubida) * _kPrecioSimulacion,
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

          // Tarifa estimada
          if (tarifaEstimada != null) ...[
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
                        'Tarifa estimada: ${_nodoBajada - _nodoSubida} nodos × \$${_kPrecioSimulacion.toStringAsFixed(2)} = \$${tarifaEstimada.toStringAsFixed(0)}',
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
