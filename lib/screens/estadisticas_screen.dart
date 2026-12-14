import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/api_config.dart';
import '../services/auth_service.dart';
import 'cambiar_password_screen.dart';

class EstadisticasScreen extends StatefulWidget {
  const EstadisticasScreen({super.key});

  @override
  State<EstadisticasScreen> createState() => _EstadisticasScreenState();
}

class _EstadisticasScreenState extends State<EstadisticasScreen> {
  Map<String, dynamic>? _estadisticas;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _cargarEstadisticas();
  }

  Future<void> _cargarEstadisticas() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/usuario/estadisticas'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          setState(() => _estadisticas = data['estadisticas']);
        }
      }
    } catch (e) {
      // Tolerado: la pantalla queda sin estadisticas si algo falla
      debugPrint('Error al cargar estadisticas: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Datos'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _cargarEstadisticas,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _estadisticas == null
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.analytics_outlined, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No hay estadísticas disponibles',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildResumenCard(),
                      const SizedBox(height: 16),
                      _buildViajesCard(),
                      const SizedBox(height: 16),
                      _buildTramosCard(),
                      const SizedBox(height: 16),
                      _buildUltimoViajeCard(),
                    ],
                  ),
      ),
    );
  }

  Widget _buildResumenCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.7),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            const Icon(Icons.person, size: 48, color: Colors.white),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    AuthService.usuario?.nombre ?? 'Usuario',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: Colors.white70, size: 20),
                  tooltip: 'Editar nombre',
                  onPressed: _editarNombre,
                ),
                IconButton(
                  icon: const Icon(Icons.lock_outline, color: Colors.white70, size: 20),
                  tooltip: 'Cambiar contraseña',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CambiarPasswordScreen()),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'RUT: ${AuthService.usuario?.rut ?? ''}',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editarNombre() async {
    final controller = TextEditingController(text: AuthService.usuario?.nombre ?? '');
    final nuevoNombre = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar nombre'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 50,
          decoration: const InputDecoration(
            labelText: 'Nombre',
            prefixIcon: Icon(Icons.person_outline),
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final nombre = controller.text.trim();
              if (nombre.length >= 2) Navigator.pop(ctx, nombre);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (nuevoNombre == null || !mounted) return;

    final resultado = await AuthService.actualizarNombre(nuevoNombre);
    if (!mounted) return;

    if (resultado['exito'] == true) {
      setState(() {}); // refresca nombre desde AuthService.usuario
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nombre actualizado'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(resultado['mensaje']?.toString() ?? 'Error al actualizar el nombre'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildViajesCard() {
    final viajesMes = _estadisticas?['viajes_mes'] ?? 0;
    final viajesAnio = _estadisticas?['viajes_anio'] ?? 0;
    final viajesTotales = _estadisticas?['viajes_totales'] ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.directions_bus, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Viajes',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(),
            _statRow('Este mes', '$viajesMes'),
            _statRow('Este año', '$viajesAnio'),
            _statRow('Total', '$viajesTotales'),
          ],
        ),
      ),
    );
  }

  Widget _buildTramosCard() {
    final tramosMes = _estadisticas?['tramos_mes'] ?? 0;
    final tramosAnio = _estadisticas?['tramos_anio'] ?? 0;
    final tramosTotales = _estadisticas?['tramos_totales'] ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.route, color: Theme.of(context).colorScheme.secondary),
                const SizedBox(width: 8),
                Text(
                  'Tramos Recorridos',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(),
            _statRow('Este mes', '$tramosMes'),
            _statRow('Este año', '$tramosAnio'),
            _statRow('Total', '$tramosTotales'),
          ],
        ),
      ),
    );
  }

  Widget _buildUltimoViajeCard() {
    final ultimoViaje = _estadisticas?['ultimo_viaje_fecha'];
    String fechaStr = 'Sin viajes aún';

    if (ultimoViaje != null) {
      try {
        final fecha = DateTime.parse(ultimoViaje);
        fechaStr = '${fecha.day}/${fecha.month}/${fecha.year} ${fecha.hour}:${fecha.minute.toString().padLeft(2, '0')}';
      } catch (e) {
        fechaStr = ultimoViaje;
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.access_time, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  'Último Viaje',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(),
            Text(
              fechaStr,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }
}
