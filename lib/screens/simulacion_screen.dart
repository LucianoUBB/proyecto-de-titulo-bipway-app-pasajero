import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/qr_security.dart';

// Fallback offline de tarifa (el oficial lo calcula el backend).
// Tarifario Buses Rayen: mínima $2.000 hasta 10 km; después crece por km
// hasta la ruta completa ($4.800 / 68.1 km). Estima km por nodo promedio.
const double _kTarifaMinima = 2000;
const double _kKmInicial = 10;
const double _kKmPosterior = (4800 - 2000) / (68.1 - 10);
const double _kKmPorNodo = 68.1 / 180;

double _tarifaFallbackOffline(int nodos) {
  final dKm = nodos * _kKmPorNodo;
  if (dKm <= _kKmInicial) return _kTarifaMinima;
  return _kTarifaMinima + (dKm - _kKmInicial) * _kKmPosterior;
}

// Pantalla de simulacion con 2 QRs de prueba independientes (subida/bajada)
class SimulacionScreen extends StatefulWidget {
  const SimulacionScreen({super.key});

  @override
  State<SimulacionScreen> createState() => _SimulacionScreenState();
}

class _SimulacionScreenState extends State<SimulacionScreen> {
  int _selectedTab = 0;

  int _nodoSubida = 1;
  String _qrSubida = '';
  int _segSubida = 30;
  Timer? _timerSubida;

  int _nodoBajada = 400;
  String _qrBajada = '';
  int _segBajada = 30;
  Timer? _timerBajada;

  // Estimacion de tarifa (backend o fallback local)
  int? _tarifaEstimada;
  bool _estimacionOffline = false;

  final _random = Random();

  @override
  void initState() {
    super.initState();
    _generarQrSubida();
    _generarQrBajada();
    _actualizarEstimacion();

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
    super.dispose();
  }

  void _generarQrSubida() {
    _nodoSubida = _random.nextInt(180) + 1;
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final userId = AuthService.usuario?.userId ?? 1;
    final datos = 'B1|1|I|T$timestamp|N$_nodoSubida|U$userId';
    final firma = QrSecurity.firmar(datos);
    final qr = '$datos|$firma';
    setState(() => _qrSubida = qr);
    unawaited(_actualizarEstimacion());
  }

  void _generarQrBajada() {
    final minBajada = _nodoSubida + 1;
    _nodoBajada = minBajada + _random.nextInt(180 - minBajada);
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final userId = AuthService.usuario?.userId ?? 1;
    final datos = 'B1|1|I|T$timestamp|N$_nodoBajada|U$userId';
    final firma = QrSecurity.firmar(datos);
    final qr = '$datos|$firma';
    setState(() => _qrBajada = qr);
    unawaited(_actualizarEstimacion());
  }

  // Pide la tarifa al backend (misma formula del cobro real); sin red usa fallback local
  Future<void> _actualizarEstimacion() async {
    try {
      final response = await ApiClient.post(
        '/api/simular/tarifa',
        body: {
          'nodo_subida': _nodoSubida,
          'nodo_bajada': _nodoBajada,
          'ruta_id': 1,
        },
      );
      final data = jsonDecode(response.body);
      if (!mounted) return;
      if (response.statusCode == 200 && data['exito'] == true) {
        setState(() {
          _tarifaEstimada = data['datos']['tarifa'];
          _estimacionOffline = false;
        });
        return;
      }
      setState(() => _estimacionOffline = true);
    } catch (_) {
      if (mounted) setState(() => _estimacionOffline = true);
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
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          if (_tarifaEstimada != null || _estimacionOffline) ...[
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
                        _tarifaEstimada != null
                            ? 'Tarifa estimada: \$$_tarifaEstimada (${_nodoBajada - _nodoSubida} nodos)'
                            : '≈ Tarifa estimada local: \$${_tarifaFallbackOffline(_nodoBajada - _nodoSubida).toStringAsFixed(0)} (${_nodoBajada - _nodoSubida} nodos)',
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
