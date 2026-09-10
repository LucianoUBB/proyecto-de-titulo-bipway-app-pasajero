import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/tablet_service.dart';
import 'tablet_chofer_screen.dart';
import 'historial_screen.dart';
import 'estadisticas_screen.dart';
import 'configuracion_chofer_screen.dart';
import 'login_screen.dart';

class HomeChoferScreen extends StatefulWidget {
  const HomeChoferScreen({super.key});

  @override
  State<HomeChoferScreen> createState() => _HomeChoferScreenState();
}

class _HomeChoferScreenState extends State<HomeChoferScreen> {
  bool _jornadaActiva = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _verificarJornada();
  }

  Future<void> _verificarJornada() async {
    setState(() => _isLoading = true);
    setState(() {
      _jornadaActiva = TabletService.jornadaActiva;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BipWay Chofer'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService.logout();
              if (!mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildHome(),
    );
  }

  Widget _buildHome() {
    final usuario = AuthService.usuario;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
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
                  Theme.of(context).colorScheme.primaryContainer,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                const Icon(Icons.person, size: 48, color: Colors.white),
                const SizedBox(height: 12),
                Text(
                  usuario?.nombre ?? 'Chofer',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'RUT: ${usuario?.rut ?? ''}',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                if (_jornadaActiva) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle, color: Colors.white, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Jornada activa',
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          'Menú',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 1.2,
          children: [
            _menuCard(
              icon: Icons.directions_bus,
              label: 'Jornada',
              subtitle: _jornadaActiva ? 'Ver QR / Cerrar' : 'Iniciar',
              color: Colors.green,
              badge: _jornadaActiva ? 'Activa' : null,
              onTap: () => _abrirJornada(),
            ),
            _menuCard(
              icon: Icons.history,
              label: 'Historial',
              subtitle: 'Viajes realizados',
              color: Colors.blue,
              onTap: () => _abrirHistorial(),
            ),
            _menuCard(
              icon: Icons.analytics,
              label: 'Estadísticas',
              subtitle: 'Mi desempeño',
              color: Colors.orange,
              onTap: () => _abrirEstadisticas(),
            ),
            _menuCard(
              icon: Icons.settings,
              label: 'Configuración',
              subtitle: 'Ajustes',
              color: Colors.grey,
              onTap: () => _abrirConfiguracion(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _menuCard({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    String? badge,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 40, color: color),
                  if (badge != null)
                    Positioned(
                      top: -8,
                      right: -12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _abrirJornada() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TabletChoferScreen()),
    ).then((_) => _verificarJornada());
  }

  void _abrirHistorial() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HistorialScreen()),
    );
  }

  void _abrirEstadisticas() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EstadisticasScreen()),
    );
  }

  void _abrirConfiguracion() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ConfiguracionChoferScreen()),
    );
  }
}
