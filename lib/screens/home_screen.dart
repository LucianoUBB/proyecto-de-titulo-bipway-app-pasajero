import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../widgets/balance_card.dart';
import '../services/auth_service.dart';
import '../services/saldo_service.dart';
import '../services/deuda_service.dart';
import '../services/movimiento_service.dart';
import 'saldo_screen.dart';
import 'estadisticas_screen.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';
import 'movimientos_screen.dart';
import 'cuenta_suspendida_screen.dart';
import 'deuda_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  double _saldo = 0;
  bool _isLoading = true;
  bool _tieneDeuda = false;
  double _montoDeuda = 0;
  bool _suspensionDeuda = false;
  List<Map<String, dynamic>> _movimientos = [];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _isLoading = true);
    try {
      _saldo = await SaldoService.getSaldo();
      final deuda = await DeudaService.verificarDeuda();
      _tieneDeuda = deuda['tiene_deuda'] == true;
      _montoDeuda = (deuda['monto_deuda'] ?? 0).toDouble();
      _suspensionDeuda = deuda['suspension_deuda'] == true;
      _movimientos = await MovimientoService.obtenerMovimientos(limite: 5);
    } catch (e) {
      _saldo = AuthService.usuario?.saldo ?? 0;
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BipWay'),
        leading: const Icon(Icons.receipt_long),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outlined),
            onPressed: _showProfileDialog,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _cargarDatos,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Alerta de deuda
            if (_tieneDeuda) ...[
              _buildDeudaAlert(),
              const SizedBox(height: 16),
            ],

            // Saldo
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : BalanceCard(balance: _saldo),
            const SizedBox(height: 12),

            // Boton recargar
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SaldoScreen()),
                  );
                  if (result == true) _cargarDatos();
                },
                icon: const Icon(Icons.account_balance_wallet),
                label: const Text('Recargar Saldo', style: TextStyle(fontSize: 16)),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Movimientos de saldo
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Movimientos de saldo',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const MovimientosScreen()),
                    );
                  },
                  child: const Text('Ver mas'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Lista de movimientos
            if (_movimientos.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long, size: 48, color: Colors.grey[300]),
                      const SizedBox(height: 12),
                      Text(
                        'Sin movimientos',
                        style: TextStyle(color: Colors.grey[500], fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tus recargas y viajes aparecerán aquí',
                        style: TextStyle(color: Colors.grey[400], fontSize: 13),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._movimientos.map((m) => _buildMovimientoCard(m)),
          ],
        ),
      ),
    );
  }

  Widget _buildDeudaAlert() {
    final suspendido = _suspensionDeuda;
    final colorBase = suspendido ? Colors.red : Colors.orange;
    final montoTxt = '\$${_montoDeuda.toStringAsFixed(0)}';

    return Card(
      color: suspendido ? Colors.red.shade50 : Colors.orange.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: suspendido ? Colors.red.shade200 : Colors.orange.shade200),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DeudaScreen()),
          );
          if (mounted) _cargarDatos();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                suspendido ? Icons.block_rounded : Icons.warning_amber_rounded,
                size: 40,
                color: colorBase.shade700,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      suspendido
                          ? 'Cuenta suspendida por deuda excedida'
                          : 'Tienes deuda pendiente',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colorBase.shade700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      suspendido
                          ? 'Debes $montoTxt. Recarga la totalidad para volver a viajar.'
                          : 'Debes $montoTxt (tope \$12.000). Puedes seguir abordando; toca para ver el detalle.',
                      style: TextStyle(color: colorBase.shade600),
                    ),
                  ],
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: colorBase.shade700),
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SaldoScreen()),
                  );
                  if (result == true) _cargarDatos();
                },
                child: const Text('Recargar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMovimientoCard(Map<String, dynamic> movimiento) {
    final esIngreso = movimiento['color'] == 'verde';
    final monto = (movimiento['monto'] ?? 0).toDouble();
    final fecha = movimiento['fecha'] ?? '';
    final descripcion = movimiento['descripcion'] ?? '';

    String fechaFormateada = '';
    if (fecha.isNotEmpty) {
      try {
        final dt = DateTime.parse(fecha);
        fechaFormateada = DateFormat('dd/MM HH:mm').format(dt);
      } catch (e) {
        fechaFormateada = fecha;
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: esIngreso ? Colors.green.shade50 : Colors.red.shade50,
          child: Icon(
            esIngreso ? Icons.add_circle : Icons.directions_bus,
            color: esIngreso ? Colors.green : Colors.red,
          ),
        ),
        title: Text(
          descripcion,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          fechaFormateada,
          style: TextStyle(color: Colors.grey[500], fontSize: 12),
        ),
        trailing: Text(
          '${esIngreso ? '+' : '-'}\$${monto.toStringAsFixed(0)}',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: esIngreso ? Colors.green : Colors.red,
          ),
        ),
      ),
    );
  }

  void _showProfileDialog() {
    final usuario = AuthService.usuario;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.person, size: 48),
        title: Row(
          children: [
            Expanded(
              child: Text(usuario?.nombre ?? 'Usuario'),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Cerrar',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('RUT', usuario?.rut ?? ''),
            _infoRow('Email', usuario?.email ?? ''),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.analytics, color: Color(0xFF1565C0)),
              title: const Text('Mis Estadísticas'),
              contentPadding: EdgeInsets.zero,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EstadisticasScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.pause_circle_outline, color: Colors.orange),
              title: const Text('Suspender cuenta'),
              contentPadding: EdgeInsets.zero,
              onTap: () {
                Navigator.pop(context);
                _confirmarSuspension();
              },
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OnboardingScreen()),
              );
            },
            icon: const Icon(Icons.help_outline),
            label: const Text('Ver Tutorial'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await AuthService.logout();
              if (!mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            child: const Text('Cerrar sesion'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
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

  void _confirmarSuspension() {
    final email = AuthService.usuario?.email ?? '';
    bool aceptado = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded, size: 48, color: Colors.orange),
          title: const Text('¿Desea suspender su cuenta?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Warning
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline, size: 18, color: Colors.orange[800]),
                          const SizedBox(width: 8),
                          Text(
                            'Advertencia',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange[800],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Al suspender tu cuenta:',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      const Text('• No podrás iniciar sesión en la aplicación.'),
                      const Text('• Tus datos y historial se conservarán.'),
                      const SizedBox(height: 8),
                      const Text(
                        'Para recuperar el acceso:',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      const Text('• Recibirás un correo con un enlace de reactivación.'),
                      const Text('• Haz clic en el enlace para reactivar tu cuenta.'),
                      const Text('• El enlace expira en 48 horas.'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Pregunta
                const Text(
                  '¿Estás seguro de que deseas suspender tu cuenta?',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
                const SizedBox(height: 12),
                // Checkbox obligatorio
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: aceptado,
                      onChanged: (value) {
                        setDialogState(() => aceptado = value ?? false);
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setDialogState(() => aceptado = !aceptado),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            'He leído la información y comprendo que mi cuenta será desactivada hasta que la reactivace mediante el enlace que se enviará a mi correo.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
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
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: aceptado
                  ? () async {
                      Navigator.pop(ctx);
                      final resultado = await AuthService.suspenderCuenta();
                      if (!mounted) return;
                      if (resultado['exito'] == true) {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CuentaSuspendidaScreen(email: email),
                          ),
                          (route) => false,
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(resultado['mensaje'] ?? 'Error al suspender'),
                            backgroundColor: Colors.red,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  : null,
              child: const Text('Suspender cuenta'),
            ),
          ],
        ),
      ),
    );
  }
}
