import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main_screen.dart';

class PermisosScreen extends StatefulWidget {
  const PermisosScreen({super.key});

  @override
  State<PermisosScreen> createState() => _PermisosScreenState();
}

class _PermisosScreenState extends State<PermisosScreen> {
  bool _camara = false;
  bool _ubicacion = false;
  bool _nfc = false;
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    _verificarPermisos();
  }

  Future<void> _verificarPermisos() async {
    final camara = await Permission.camera.status;
    final ubicacion = await Permission.location.status;

    setState(() {
      _camara = camara.isGranted;
      _ubicacion = ubicacion.isGranted;
      _nfc = true; // NFC no requiere permiso runtime en Android
    });
  }

  Future<void> _solicitarPermisos() async {
    setState(() => _procesando = true);

    // Solicitar cámara
    if (!_camara) {
      final result = await Permission.camera.request();
      setState(() => _camara = result.isGranted);
    }

    // Solicitar ubicación
    if (!_ubicacion) {
      final result = await Permission.location.request();
      setState(() => _ubicacion = result.isGranted);
    }

    // Marcar que los permisos fueron solicitados
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('permisos_solicitados', true);

    setState(() => _procesando = false);

    if (mounted) {
      _continuar();
    }
  }

  void _continuar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('permisos_solicitados', true);

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainScreen(tipoUsuario: 'pasajero'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.security,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 24),
              const Text(
                'Permisos necesarios',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'BipWay necesita estos permisos para funcionar correctamente.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
              const SizedBox(height: 40),

              // Cámara
              _permisoTile(
                icon: Icons.camera_alt,
                titulo: 'Cámara',
                descripcion: 'Para escanear códigos QR del bus',
                concedido: _camara,
              ),
              const SizedBox(height: 16),

              // Ubicación
              _permisoTile(
                icon: Icons.location_on,
                titulo: 'Ubicación',
                descripcion: 'Para registrar tu posición al subir y bajar',
                concedido: _ubicacion,
              ),
              const SizedBox(height: 16),

              // NFC
              _permisoTile(
                icon: Icons.nfc,
                titulo: 'NFC',
                descripcion: 'Para pagos sin contacto al bajar del bus',
                concedido: _nfc,
              ),
              const SizedBox(height: 40),

              // Botón solicitar
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  onPressed: _procesando ? null : _solicitarPermisos,
                  icon: _procesando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check),
                  label: Text(_procesando ? 'Solicitando permisos...' : 'Conceder permisos'),
                ),
              ),
              const SizedBox(height: 12),

              // Saltar
              TextButton(
                onPressed: _continuar,
                child: Text(
                  'Saltar por ahora',
                  style: TextStyle(color: Colors.grey[500]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _permisoTile({
    required IconData icon,
    required String titulo,
    required String descripcion,
    required bool concedido,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: concedido ? Colors.green[50] : Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: concedido ? Colors.green : Colors.grey[300]!,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: concedido ? Colors.green : Colors.grey, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(descripcion, style: TextStyle(fontSize: 13, color: Colors.grey[600])),
              ],
            ),
          ),
          Icon(
            concedido ? Icons.check_circle : Icons.radio_button_unchecked,
            color: concedido ? Colors.green : Colors.grey,
          ),
        ],
      ),
    );
  }
}
