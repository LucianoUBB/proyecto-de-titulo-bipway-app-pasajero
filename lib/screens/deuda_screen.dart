import 'package:flutter/material.dart';
import '../services/deuda_service.dart';
import 'saldo_screen.dart';

class DeudaScreen extends StatefulWidget {
  const DeudaScreen({super.key});

  @override
  State<DeudaScreen> createState() => _DeudaScreenState();
}

class _DeudaScreenState extends State<DeudaScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _deuda = {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarDeuda();
  }

  Future<void> _cargarDeuda() async {
    setState(() => _isLoading = true);
    try {
      final deuda = await DeudaService.verificarDeuda();
      setState(() {
        _deuda = deuda;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Estado de Cuenta'),
        leading: const Icon(Icons.account_balance_wallet),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : _buildContent(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _cargarDeuda,
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final tieneDeuda = _deuda['tiene_deuda'] == true;
    final suspendido = _deuda['suspension_deuda'] == true;
    final saldoActual = (_deuda['saldo_actual'] ?? 0.0).toDouble();
    final montoDeuda = (_deuda['monto_deuda'] ?? 0.0).toDouble();

    final String titulo;
    if (suspendido) {
      titulo = 'Cuenta Suspendida';
    } else if (tieneDeuda) {
      titulo = 'Tienes Deuda';
    } else {
      titulo = 'Sin Deuda';
    }

    return RefreshIndicator(
      onRefresh: _cargarDeuda,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Estado principal
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: tieneDeuda
                    ? [Colors.red.shade400, Colors.red.shade700]
                    : [const Color(0xFF1565C0), const Color(0xFF0D47A1)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: (tieneDeuda ? Colors.red : const Color(0xFF1565C0)).withAlpha(76),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(
                  tieneDeuda ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                  size: 64,
                  color: Colors.white,
                ),
                const SizedBox(height: 16),
                Text(
                  titulo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (tieneDeuda) ...[
                  Text(
                    '\$${montoDeuda.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    suspendido
                        ? 'Recarga la totalidad de la deuda para volver a abordar'
                        : 'Puedes seguir abordando mientras la deuda no supere el tope de \$12.000',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ] else ...[
                  Text(
                    '\$${saldoActual.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tu saldo esta al dia',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Detalles
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Detalles', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  _detalleRow('Saldo actual', '\$${saldoActual.toStringAsFixed(0)}'),
                  if (tieneDeuda) ...[
                    const Divider(),
                    _detalleRow('Monto de deuda', '\$${montoDeuda.toStringAsFixed(0)}', esNegativo: true),
                    const Divider(),
                    _detalleRow('Tope de deuda', '\$12.000'),
                  ],
                  const Divider(),
                  _detalleRow(
                    'Estado',
                    suspendido ? 'Suspendido' : (tieneDeuda ? 'Con deuda' : 'Al dia'),
                    color: suspendido
                        ? Colors.red
                        : (tieneDeuda ? Colors.orange : Colors.green),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Acciones
          if (tieneDeuda) ...[
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SaldoScreen()),
                  );
                  if (result == true) _cargarDeuda();
                },
                icon: const Icon(Icons.account_balance_wallet),
                label: const Text('Recargar Saldo', style: TextStyle(fontSize: 16)),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      icon: const Icon(Icons.info_outline, size: 48, color: Color(0xFF1565C0)),
                      title: const Text('¿Que es la deuda?'),
                      content: const Text(
                        'La deuda se genera cuando no escaneas el código QR al bajar del bus. '
                        'El sistema aplica la tarifa maxima desde tu punto de subida hasta el terminal de destino.\n\n'
                        'Puedes seguir abordando mientras la deuda no supere los \$12.000. '
                        'Si la superas, no podrás abordar hasta recargar y pagar la totalidad.\n\n'
                        'Para evitar deudas, siempre escanea al bajar.',
                      ),
                      actions: [
                        FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Entendido'),
                        ),
                      ],
                    ),
                  );
                },
                icon: const Icon(Icons.help_outline),
                label: const Text('¿Por que tengo deuda?'),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SaldoScreen()),
                  );
                  if (result == true) _cargarDeuda();
                },
                icon: const Icon(Icons.add),
                label: const Text('Recargar Saldo', style: TextStyle(fontSize: 16)),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detalleRow(String label, String value, {Color? color, bool esNegativo = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: esNegativo ? Colors.red : color,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}
