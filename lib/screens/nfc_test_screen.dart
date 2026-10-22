import 'package:flutter/material.dart';
import '../services/nfc_test_service.dart';
import '../services/nfc_bajada_api.dart';
import '../services/gps_service.dart';
import '../services/auth_service.dart';

/// Pantalla de prueba NFC para BipWay.
/// Modo Reader: lee tags NFC y ejecuta cobro real contra el backend.
class NfcTestScreen extends StatefulWidget {
  const NfcTestScreen({super.key});

  @override
  State<NfcTestScreen> createState() => _NfcTestScreenState();
}

class _NfcTestScreenState extends State<NfcTestScreen> {
  // NFC hardware
  bool _nfcAvailable = false;
  bool _checking = true;

  // Reader state
  bool _isReading = false;
  NfcTestResult? _readResult;

  // Payment state
  bool _processingPayment = false;
  Map<String, dynamic>? _paymentResult;

  // Log
  final List<String> _log = [];

  @override
  void initState() {
    super.initState();
    _checkNfc();
  }

  @override
  void dispose() {
    NfcTestService.stopSession();
    super.dispose();
  }

  void _addLog(String msg) {
    setState(() {
      _log.insert(0, '${DateTime.now().toString().substring(11, 19)} $msg');
      if (_log.length > 50) _log.removeLast();
    });
  }

  Future<void> _checkNfc() async {
    setState(() => _checking = true);
    final available = await NfcTestService.isNfcAvailable();
    setState(() {
      _nfcAvailable = available;
      _checking = false;
    });
    _addLog(available ? 'NFC disponible' : 'NFC NO disponible');
  }

  // ================================================================
  //  READER: Leer tag NFC
  // ================================================================

  Future<void> _startReading() async {
    setState(() {
      _isReading = true;
      _readResult = null;
      _paymentResult = null;
    });
    _addLog('Lector NFC activado. Acerca un tag...');

    final result = await NfcTestService.readNfcTag();

    setState(() {
      _readResult = result;
      _isReading = false;
    });

    if (result.exito) {
      _addLog('Tag leído: ${result.mensaje}');
      if (result.isBipWay) {
        _addLog('Formato BipWay detectado');
      }
    } else {
      _addLog('Error lectura: ${result.mensaje}');
    }
  }

  // ================================================================
  //  PAGO: Ejecutar cobro real contra el backend
  // ================================================================

  Future<void> _processPayment() async {
    if (_readResult == null || !_readResult!.exito) return;

    setState(() {
      _processingPayment = true;
      _paymentResult = null;
    });
    _addLog('Procesando cobro...');

    try {
      final posicion = await GpsService.obtenerUbicacion();

      final resultado = await NfcBajadaApi.registrarBajada(
        latitud: posicion.latitude,
        longitud: posicion.longitude,
      );

      setState(() {
        _paymentResult = resultado;
        _processingPayment = false;
      });

      if (resultado['exito'] == true) {
        _addLog('COBRO EXITOSO: \$${resultado['tarifa']}');
        _addLog('Saldo anterior: \$${resultado['saldo_anterior']}');
        _addLog('Saldo nuevo: \$${resultado['saldo_nuevo']}');
        await AuthService.refreshUser();
      } else {
        _addLog('ERROR cobro: ${resultado['mensaje']}');
      }
    } catch (e) {
      setState(() => _processingPayment = false);
      _addLog('ERROR: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Prueba NFC BipWay'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.nfc), text: 'Lector'),
              Tab(icon: Icon(Icons.receipt_long), text: 'Log'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildReaderTab(),
            _buildLogTab(),
          ],
        ),
      ),
    );
  }

  // ================================================================
  //  TAB READER
  // ================================================================

  Widget _buildReaderTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildNfcStatus(),
          const SizedBox(height: 20),

          const Text(
            'Leer tag NFC y procesar cobro',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Acerca un tag NFC o un lector RFID al teléfono. '
            'Si tienes un viaje activo, se procesará el cobro automáticamente.',
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
          ),
          const SizedBox(height: 20),

          // Botón leer
          FilledButton.icon(
            onPressed: _nfcAvailable && !_isReading ? _startReading : null,
            icon: _isReading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.nfc),
            label: Text(_isReading ? 'Esperando tag NFC...' : 'Leer tag NFC'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
              backgroundColor: Colors.blue,
            ),
          ),
          const SizedBox(height: 20),

          // Resultado lectura
          if (_readResult != null) _buildReadResult(),
          const SizedBox(height: 16),

          // Botón cobro
          if (_readResult != null && _readResult!.exito)
            FilledButton.icon(
              onPressed: _processingPayment ? null : _processPayment,
              icon: _processingPayment
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.payment),
              label: Text(_processingPayment ? 'Procesando cobro...' : 'Ejecutar cobro real'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                backgroundColor: Colors.orange,
              ),
            ),
          const SizedBox(height: 16),

          // Resultado cobro
          if (_paymentResult != null) _buildPaymentResult(),
        ],
      ),
    );
  }

  // ================================================================
  //  TAB LOG
  // ================================================================

  Widget _buildLogTab() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          color: Colors.grey[100],
          child: Row(
            children: [
              const Icon(Icons.terminal, size: 20),
              const SizedBox(width: 8),
              const Text('Log de pruebas', style: TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() => _log.clear()),
                child: const Text('Limpiar'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _log.isEmpty
              ? Center(
                  child: Text(
                    'Sin eventos. Usa el lector NFC.',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _log.length,
                  itemBuilder: (context, index) {
                    final entry = _log[index];
                    final isError = entry.contains('ERROR');
                    final isSuccess = entry.contains('EXITOSO') || entry.contains('detectado');
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        entry,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: isError
                              ? Colors.red
                              : isSuccess
                                  ? Colors.green[700]
                                  : Colors.grey[800],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ================================================================
  //  COMPONENTES
  // ================================================================

  Widget _buildNfcStatus() {
    if (_checking) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Verificando NFC...'),
            ],
          ),
        ),
      );
    }

    return Card(
      color: _nfcAvailable ? Colors.green[50] : Colors.red[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              _nfcAvailable ? Icons.check_circle : Icons.error,
              color: _nfcAvailable ? Colors.green : Colors.red,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _nfcAvailable ? 'NFC Disponible' : 'NFC No Disponible',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _nfcAvailable ? Colors.green[800] : Colors.red[800],
                    ),
                  ),
                  Text(
                    _nfcAvailable
                        ? 'Hardware NFC funcionando'
                        : 'Activa NFC en Ajustes del dispositivo',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            IconButton(icon: const Icon(Icons.refresh), onPressed: _checkNfc),
          ],
        ),
      ),
    );
  }

  Widget _buildReadResult() {
    final r = _readResult!;
    return Card(
      color: r.exito
          ? (r.isBipWay ? Colors.green[50] : Colors.blue[50])
          : Colors.red[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  r.exito
                      ? (r.isBipWay ? Icons.check_circle : Icons.info)
                      : Icons.error,
                  color: r.exito
                      ? (r.isBipWay ? Colors.green : Colors.blue)
                      : Colors.red,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    r.mensaje,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: r.exito
                          ? (r.isBipWay ? Colors.green[800] : Colors.blue[800])
                          : Colors.red[800],
                    ),
                  ),
                ),
              ],
            ),
            if (r.isBipWay && r.parsedData?['bipway_data'] != null) ...[
              const Divider(),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DATOS BIPWAY DETECTADOS',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ...((r.parsedData!['bipway_data'] as Map<String, dynamic>)
                        .entries
                        .map((e) => Text(
                              '${e.key}: ${e.value}',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                              ),
                            ))),
                  ],
                ),
              ),
            ],
            if (r.parsedData != null && !r.isBipWay) ...[
              const Divider(),
              ...r.parsedData!.entries
                  .where((e) => e.key != 'records')
                  .map((e) => Text(
                        '${e.key}: ${e.value}',
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                      )),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentResult() {
    final r = _paymentResult!;
    final exito = r['exito'] == true;

    return Card(
      color: exito ? Colors.green[50] : Colors.red[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  exito ? Icons.check_circle : Icons.error,
                  color: exito ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 8),
                Text(
                  exito ? 'COBRO EXITOSO' : 'ERROR EN COBRO',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: exito ? Colors.green[800] : Colors.red[800],
                  ),
                ),
              ],
            ),
            if (exito) ...[
              const Divider(),
              _resumenRow('Tramos', '${r['tramos_recorridos'] ?? '-'}'),
              _resumenRow('Tarifa', '\$${r['tarifa'] ?? '-'}'),
              _resumenRow('Saldo anterior', '\$${r['saldo_anterior'] ?? '-'}'),
              _resumenRow('Saldo nuevo', '\$${r['saldo_nuevo'] ?? '-'}'),
            ] else ...[
              const SizedBox(height: 8),
              Text(r['mensaje'] ?? 'Error desconocido'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _resumenRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
