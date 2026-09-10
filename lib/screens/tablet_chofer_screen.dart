import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/tablet_service.dart';
import '../services/chofer_service.dart';

class TabletChoferScreen extends StatefulWidget {
  const TabletChoferScreen({super.key});

  @override
  State<TabletChoferScreen> createState() => _TabletChoferScreenState();
}

class _TabletChoferScreenState extends State<TabletChoferScreen> {
  bool _jornadaActiva = false;
  int _busId = 0;
  int _rutaId = 1;
  String _direccion = 'IDA';
  bool _autoDetectActivo = false;
  double _recaudacion = 0;
  int _viajesTotales = 0;
  bool _isLoading = true;
  String _qrData = '';
  Timer? _qrTimer;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _verificarJornada();
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_jornadaActiva) _refreshStats();
    });
  }

  @override
  void dispose() {
    _qrTimer?.cancel();
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _verificarJornada() async {
    setState(() => _isLoading = true);
    try {
      final result = await ChoferService.jornadaActual();
      if (result['exito'] == true && result['jornada'] != null) {
        final jornada = result['jornada'];
        setState(() {
          _jornadaActiva = true;
          _busId = jornada['bus_id'] ?? 0;
          _rutaId = jornada['ruta_id'] ?? 1;
          _recaudacion = (result['recaudacion_acumulada'] ?? 0).toDouble();
          _viajesTotales = result['viajes_realizados'] ?? 0;
        });
        _direccion = TabletService.direccionActual;
        _autoDetectActivo = TabletService.autoDetectActivo;
        _iniciarQrTimer();
      } else {
        setState(() => _jornadaActiva = false);
      }
    } catch (e) {
      setState(() => _jornadaActiva = false);
    }
    setState(() => _isLoading = false);
  }

  Future<void> _refreshStats() async {
    try {
      final result = await ChoferService.jornadaActual();
      if (result['exito'] == true && mounted) {
        setState(() {
          _recaudacion = (result['recaudacion_acumulada'] ?? 0).toDouble();
          _viajesTotales = result['viajes_realizados'] ?? 0;
        });
      }
    } catch (_) {}
  }

  void _iniciarQrTimer() {
    _generarQr();
    _qrTimer = Timer.periodic(const Duration(seconds: 30), (_) => _generarQr());
  }

  void _generarQr() {
    if (!_jornadaActiva) return;
    final qr = TabletService.generarQrComprimido(
      busId: _busId,
      rutaId: _rutaId,
      direccion: _direccion,
    );
    setState(() => _qrData = qr);
  }

  Future<void> _iniciarJornada() async {
    int? busSeleccionado;
    String direccionSeleccionada = 'IDA';
    List<Map<String, dynamic>> buses = [];

    try {
      buses = await TabletService.obtenerBuses();
    } catch (e) {
      buses = [];
    }

    if (!mounted) return;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.play_arrow, color: Colors.green),
              SizedBox(width: 8),
              Text('Iniciar Jornada'),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: busSeleccionado,
                  decoration: const InputDecoration(
                    labelText: 'Seleccionar Bus',
                    prefixIcon: Icon(Icons.directions_bus),
                  ),
                  items: buses.map((bus) {
                    return DropdownMenuItem<int>(
                      value: bus['id'],
                      child: Text('#${bus['id']} - ${bus['patente'] ?? ''}'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() => busSeleccionado = value);
                  },
                ),
                const SizedBox(height: 24),
                const Text('Dirección inicial:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setDialogState(() => direccionSeleccionada = 'IDA'),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: direccionSeleccionada == 'IDA'
                                ? Colors.green.shade100
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: direccionSeleccionada == 'IDA'
                                  ? Colors.green
                                  : Colors.grey.shade300,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.arrow_forward, size: 40,
                                color: direccionSeleccionada == 'IDA' ? Colors.green : Colors.grey),
                              const SizedBox(height: 8),
                              Text('IDA', style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: direccionSeleccionada == 'IDA' ? Colors.green.shade700 : Colors.grey,
                              )),
                              const Text('Chillán → Yungay', style: TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setDialogState(() => direccionSeleccionada = 'VUELTA'),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: direccionSeleccionada == 'VUELTA'
                                ? Colors.orange.shade100
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: direccionSeleccionada == 'VUELTA'
                                  ? Colors.orange
                                  : Colors.grey.shade300,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.arrow_back, size: 40,
                                color: direccionSeleccionada == 'VUELTA' ? Colors.orange : Colors.grey),
                              const SizedBox(height: 8),
                              Text('VUELTA', style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: direccionSeleccionada == 'VUELTA' ? Colors.orange.shade700 : Colors.grey,
                              )),
                              const Text('Yungay → Chillán', style: TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: busSeleccionado == null
                  ? null
                  : () => Navigator.pop(context, {
                      'bus_id': busSeleccionado,
                      'direccion': direccionSeleccionada,
                    }),
              child: const Text('Iniciar Jornada'),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;

    final int busId = result['bus_id'] ?? 0;
    final String direccion = result['direccion'] ?? 'IDA';

    if (busId == 0) return;

    setState(() => _isLoading = true);
    final iniciarResult = await TabletService.iniciarJornada(
      busId: busId,
      direccion: direccion,
    );

    if (!mounted) return;

    if (iniciarResult['exito'] == true) {
      setState(() {
        _jornadaActiva = true;
        _busId = busId;
        _direccion = direccion;
        _autoDetectActivo = false;
      });
      _iniciarQrTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Jornada iniciada - Dirección: $_direccion'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(iniciarResult['mensaje'] ?? 'Error al iniciar jornada'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    setState(() => _isLoading = false);
  }

  Future<void> _cerrarJornada() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, size: 48, color: Colors.orange),
        title: const Text('Cerrar Jornada'),
        content: const Text('¿Estás seguro de cerrar la jornada actual?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar Jornada'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    _qrTimer?.cancel();

    final result = await TabletService.cerrarJornada();

    if (!mounted) return;

    if (result['exito'] == true) {
      setState(() {
        _jornadaActiva = false;
        _recaudacion = 0;
        _viajesTotales = 0;
        _qrData = '';
      });

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.check_circle, size: 48, color: Colors.green),
          title: const Text('Jornada Cerrada'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _resumenRow('Bus', '#$_busId'),
              _resumenRow('Dirección', _direccion),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['mensaje'] ?? 'Error al cerrar'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    setState(() => _isLoading = false);
  }

  Future<void> _cambiarDireccion(String nuevaDireccion) async {
    final result = await TabletService.cambiarDireccion(nuevaDireccion);
    if (result['exito'] == true && mounted) {
      setState(() {
        _direccion = nuevaDireccion;
        _autoDetectActivo = false;
      });
      _generarQr();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Dirección cambiada a $nuevaDireccion'),
          backgroundColor: Colors.blue,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _toggleAutoDetect() async {
    final nuevoEstado = !_autoDetectActivo;
    final result = await TabletService.toggleAutoDetect(nuevoEstado);
    if (result['exito'] == true && mounted) {
      setState(() => _autoDetectActivo = nuevoEstado);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(nuevoEstado ? 'Auto-detección activada' : 'Auto-detección desactivada'),
          backgroundColor: Colors.blue,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!_jornadaActiva) {
      return _buildSinJornada();
    }

    return _buildConJornada();
  }

  Widget _buildSinJornada() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.directions_bus_filled, size: 120, color: Colors.grey[300]),
            const SizedBox(height: 24),
            const Text(
              'Sin Jornada Activa',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Inicia tu jornada para comenzar a operar',
              style: TextStyle(fontSize: 16, color: Colors.grey[500]),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: 300,
              height: 60,
              child: FilledButton.icon(
                onPressed: _iniciarJornada,
                icon: const Icon(Icons.play_arrow, size: 28),
                label: const Text('Iniciar Jornada', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConJornada() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              children: [
                _buildDireccionPanel(),
                const SizedBox(height: 16),
                _buildQrCard(),
              ],
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                _buildStatusCard(),
                const SizedBox(height: 16),
                _buildStatsRow(),
                const SizedBox(height: 16),
                _buildActionButtons(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDireccionPanel() {
    final esIda = _direccion == 'IDA';
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: esIda
                ? [Colors.green.shade700, Colors.green.shade400]
                : [Colors.orange.shade700, Colors.orange.shade400],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              esIda ? Icons.arrow_forward : Icons.arrow_back,
              size: 40,
              color: Colors.white,
            ),
            const SizedBox(width: 16),
            Column(
              children: [
                Text(
                  _direccion,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  esIda ? 'Chillán → Yungay' : 'Yungay → Chillán',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQrCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'QR para Pasajeros',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Se actualiza cada 30 segundos',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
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
                style: const TextStyle(fontSize: 14, fontFamily: 'monospace'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 8),
                const Text('Jornada Activa', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(height: 24),
            _statusRow('Bus', '#$_busId'),
            _statusRow('Ruta', '$_rutaId'),
            _statusRow('Dirección', _direccion),
            _statusRow('Auto-detect', _autoDetectActivo ? 'ON' : 'OFF'),
          ],
        ),
      ),
    );
  }

  Widget _statusRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(Icons.attach_money, size: 36, color: Colors.green),
                  const SizedBox(height: 8),
                  const Text('Recaudación', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  Text(
                    '\$${_recaudacion.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(Icons.directions_bus, size: 36, color: Colors.blue),
                  const SizedBox(height: 8),
                  const Text('Viajes', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  Text(
                    '$_viajesTotales',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('Acciones', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _actionButton(
                    icon: Icons.arrow_forward,
                    label: 'IDA',
                    color: Colors.green,
                    active: _direccion == 'IDA',
                    onTap: () => _cambiarDireccion('IDA'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _actionButton(
                    icon: Icons.arrow_back,
                    label: 'VUELTA',
                    color: Colors.orange,
                    active: _direccion == 'VUELTA',
                    onTap: () => _cambiarDireccion('VUELTA'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _toggleAutoDetect,
                icon: Icon(_autoDetectActivo ? Icons.gps_fixed : Icons.gps_off),
                label: Text(_autoDetectActivo ? 'Auto-detect ON' : 'Auto-detect OFF'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(color: _autoDetectActivo ? Colors.blue : Colors.grey),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _cerrarJornada,
                icon: const Icon(Icons.stop),
                label: const Text('Cerrar Jornada'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.15) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? color : Colors.grey.shade300,
            width: active ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: active ? color : Colors.grey, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: active ? color : Colors.grey,
                fontWeight: active ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
