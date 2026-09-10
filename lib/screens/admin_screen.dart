import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../services/auth_service.dart';
import '../services/offline_service.dart';
import 'login_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<dynamic> _choferes = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadChoferes();
  }

  Future<void> _loadChoferes() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/admin/choferes'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      if (data['exito'] == true) {
        setState(() {
          _choferes = data['choferes'] ?? [];
          _loading = false;
        });
      } else {
        setState(() {
          _error = data['mensaje'] ?? 'Error al cargar choferes';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error de conexion';
        _loading = false;
      });
    }
  }

  Future<void> _crearChofer() async {
    final rutController = TextEditingController();
    final nombreController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final telefonoController = TextEditingController();
    final fnController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Crear Chofer'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: rutController,
                decoration: const InputDecoration(
                  labelText: 'RUT',
                  hintText: '12.345.678-9',
                ),
              ),
              TextField(
                controller: nombreController,
                decoration: const InputDecoration(labelText: 'Nombre'),
              ),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              TextField(
                controller: passwordController,
                decoration: const InputDecoration(labelText: 'Contrasena'),
                obscureText: true,
              ),
              TextField(
                controller: telefonoController,
                decoration: const InputDecoration(labelText: 'Telefono (opcional)'),
              ),
              TextField(
                controller: fnController,
                decoration: const InputDecoration(
                  labelText: 'Fecha nacimiento',
                  hintText: 'YYYY-MM-DD',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (rutController.text.isEmpty ||
                  nombreController.text.isEmpty ||
                  passwordController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('RUT, nombre y contrasena son requeridos')),
                );
                return;
              }

              try {
                final response = await http.post(
                  Uri.parse('${ApiConfig.baseUrl}/api/admin/chofer'),
                  headers: AuthService.authHeaders,
                  body: jsonEncode({
                    'rut': rutController.text,
                    'nombre': nombreController.text,
                    'email': emailController.text,
                    'password': passwordController.text,
                    'telefono': telefonoController.text,
                    'fecha_nacimiento': fnController.text,
                  }),
                ).timeout(const Duration(seconds: 10));

                final data = jsonDecode(response.body);
                if (data['exito'] == true) {
                  Navigator.pop(context, true);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(data['mensaje'] ?? 'Error al crear chofer')),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Error de conexion')),
                );
              }
            },
            child: const Text('Crear'),
          ),
        ],
      ),
    );

    if (result == true) {
      _loadChoferes();
    }
  }

  Future<void> _toggleActivo(String rut, bool activo) async {
    final endpoint = activo
        ? '/api/admin/usuario/$rut/desactivar'
        : '/api/admin/usuario/$rut/activar';

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}$endpoint'),
        headers: AuthService.authHeaders,
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      if (data['exito'] == true) {
        _loadChoferes();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['mensaje'])),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error de conexion')),
      );
    }
  }

  Future<void> _syncPending() async {
    final result = await OfflineService.syncPendingTransactions();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result ? 'Sincronizacion exitosa' : 'Error en sincronizacion'),
        backgroundColor: result ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel Admin'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: _syncPending,
            tooltip: 'Sincronizar pendientes',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadChoferes,
          ),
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
      floatingActionButton: FloatingActionButton(
        onPressed: _crearChofer,
        child: const Icon(Icons.add),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadChoferes,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (_choferes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text('No hay choferes registrados', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            const Text('Presiona + para crear uno', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadChoferes,
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: _choferes.length,
        itemBuilder: (context, index) {
          final chofer = _choferes[index];
          final activo = chofer['activo'] == 1;

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: activo ? Colors.green[100] : Colors.grey[300],
                child: Icon(
                  Icons.person,
                  color: activo ? Colors.green[700] : Colors.grey[600],
                ),
              ),
              title: Text(chofer['nombre'] ?? ''),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('RUT: ${chofer['rut']}'),
                  if (chofer['email'] != null && chofer['email'].isNotEmpty)
                    Text('Email: ${chofer['email']}'),
                ],
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'toggle') {
                    _toggleActivo(chofer['rut'], activo);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(activo ? 'Desactivar' : 'Activar'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
