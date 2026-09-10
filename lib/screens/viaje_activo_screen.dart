import 'package:flutter/material.dart';
import '../models/viaje.dart';
import '../services/viaje_service.dart';
import '../services/gps_service.dart';
import '../services/auth_service.dart';

class ViajeActivoScreen extends StatefulWidget {
  const ViajeActivoScreen({super.key});

  @override
  State<ViajeActivoScreen> createState() => _ViajeActivoScreenState();
}

class _ViajeActivoScreenState extends State<ViajeActivoScreen> {
  Viaje? _viaje;
  bool _isLoading = true;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _cargarViajeActivo();
  }

  Future<void> _cargarViajeActivo() async {
    setState(() => _isLoading = true);
    try {
      _viaje = await ViajeService.viajeActivo();
    } catch (e) {
      _viaje = null;
    }
    setState(() => _isLoading = false);
  }

  Future<void> _registrarBajada() async {
    if (_viaje == null) return;

    setState(() => _isProcessing = true);

    try {
      final posicion = await GpsService.obtenerUbicacion();

      final resultado = await ViajeService.registrarBajada(
        latitud: posicion.latitude,
        longitud: posicion.longitude,
        viajeId: _viaje!.id,
      );

      if (!mounted) return;

      if (resultado['exito'] == true) {
        await AuthService.refreshUser();
        if (!mounted) return;

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            icon: const Icon(Icons.check_circle, size: 48, color: Colors.green),
            title: const Text('Viaje Completado'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _resumenRow('Nodos recorridos', '${resultado['nodos_recorridos'] ?? resultado['tramos_recorridos']}'),
                _resumenRow('Tarifa', '\$${resultado['tarifa']}'),
                _resumenRow('Saldo anterior', '\$${resultado['saldo_anterior']}'),
                _resumenRow('Saldo nuevo', '\$${resultado['saldo_nuevo']}'),
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: const Text('Entendido'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resultado['mensaje'] ?? 'Error al registrar bajada'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    setState(() => _isProcessing = false);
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

    if (_viaje == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.directions_bus, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No tienes viaje activo',
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
            SizedBox(height: 8),
            Text(
              'Escanea un QR para comenzar',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Viaje en Curso'),
        leading: const Icon(Icons.directions_bus),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: [
                    Colors.orange.shade700,
                    Colors.orange.shade400,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  const Icon(Icons.directions_bus, size: 48, color: Colors.white),
                  const SizedBox(height: 12),
                  const Text(
                    'Viaje en Curso',
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ruta #${_viaje!.idRuta ?? "?"}',
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _infoCard('Tramo de Subida', '#${_viaje!.tramoSubida}', Icons.login),
          const SizedBox(height: 12),
          _infoCard('Nodos Recorridos', '${_viaje!.nodosRecorridos}', Icons.route),
          const SizedBox(height: 12),
          _infoCard('Hora de Subida', _viaje!.fechaHoraInicio, Icons.access_time),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton.icon(
              onPressed: _isProcessing ? null : _registrarBajada,
              icon: _isProcessing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.logout),
              label: Text(
                _isProcessing ? 'Procesando...' : 'Escanear QR para Bajar',
                style: const TextStyle(fontSize: 16),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(String label, String value, IconData icon) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(label),
        subtitle: Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
