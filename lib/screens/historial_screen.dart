import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/viaje_service.dart';
import '../models/viaje.dart';

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  List<Viaje> _viajes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _cargarHistorial();
  }

  Future<void> _cargarHistorial() async {
    setState(() => _isLoading = true);
    try {
      _viajes = await ViajeService.historial(limite: 20);
    } catch (e) {
      _viajes = [];
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de Viajes'),
        leading: const Icon(Icons.history),
      ),
      body: RefreshIndicator(
        onRefresh: _cargarHistorial,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _viajes.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No hay viajes registrados',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Escanea un QR para comenzar tu primer viaje',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _viajes.length,
                    itemBuilder: (context, index) {
                      return _ViajeTile(viaje: _viajes[index]);
                    },
                  ),
      ),
    );
  }
}

class _ViajeTile extends StatelessWidget {
  final Viaje viaje;

  const _ViajeTile({required this.viaje});

  @override
  Widget build(BuildContext context) {
    final esCompletado = viaje.estado == 'completado';
    final color = esCompletado ? Colors.green : Colors.orange;
    final icon = esCompletado ? Icons.check_circle : Icons.access_time;

    String fechaStr = '';
    if (viaje.fechaHoraInicio.isNotEmpty) {
      try {
        final fecha = DateTime.parse(viaje.fechaHoraInicio);
        fechaStr = DateFormat('dd/MM/yyyy HH:mm').format(fecha);
      } catch (e) {
        fechaStr = viaje.fechaHoraInicio;
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withAlpha(25),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          'Ruta #${viaje.idRuta ?? "?"}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (fechaStr.isNotEmpty) Text(fechaStr, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 4),
            Row(
              children: [
                _tag('Subida: #${viaje.tramoSubida}', Colors.blue),
                const SizedBox(width: 8),
                if (viaje.tramoBajada != null)
                  _tag('Bajada: #${viaje.tramoBajada}', Colors.orange),
              ],
            ),
          ],
        ),
        trailing: Text(
          viaje.estado == 'completado' ? 'Completado' : 'En curso',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 11),
      ),
    );
  }
}
