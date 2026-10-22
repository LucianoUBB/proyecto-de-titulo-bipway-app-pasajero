import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/saldo_service.dart';
import '../services/recarga_service.dart';
import '../services/auth_service.dart';

class SaldoScreen extends StatefulWidget {
  const SaldoScreen({super.key});

  @override
  State<SaldoScreen> createState() => _SaldoScreenState();
}

class _SaldoScreenState extends State<SaldoScreen> {
  double _saldo = 0;
  bool _isLoading = true;
  final TextEditingController _montoController = TextEditingController();
  String? _montoError;
  double? _montoSeleccionado;
  double? _ultimaRecarga;
  Timer? _verificacionTimer;
  int _intentosVerificacion = 0;

  final List<double> _montos = [1000, 3000, 5000, 10000, 15000, 30000];

  @override
  void initState() {
    super.initState();
    _cargarSaldo();
  }

  @override
  void dispose() {
    _verificacionTimer?.cancel();
    _montoController.dispose();
    super.dispose();
  }

  Future<void> _cargarSaldo() async {
    setState(() => _isLoading = true);
    try {
      _saldo = await SaldoService.getSaldo();
    } catch (e) {
      _saldo = AuthService.usuario?.saldo ?? 0;
    }
    await _cargarUltimaRecarga();
    setState(() => _isLoading = false);
  }

  Future<void> _cargarUltimaRecarga() async {
    try {
      final historial = await RecargaService.historial();
      if (historial.isNotEmpty) {
        _ultimaRecarga = (historial.first['monto'] ?? 0).toDouble();
      }
    } catch (e) {
      _ultimaRecarga = null;
    }
  }

  void _seleccionarMonto(double monto) {
    setState(() {
      _montoSeleccionado = monto;
      _montoController.text = monto.toStringAsFixed(0);
      _montoController.selection = TextSelection.collapsed(
        offset: _montoController.text.length,
      );
      _montoError = null;
    });
  }

  void _seleccionarUltimaRecarga() {
    if (_ultimaRecarga != null) {
      setState(() {
        _montoSeleccionado = _ultimaRecarga;
        _montoController.text = _ultimaRecarga!.toStringAsFixed(0);
        _montoController.selection = TextSelection.collapsed(
          offset: _montoController.text.length,
        );
        _montoError = null;
      });
    }
  }

  void _onMontoCustomChanged() {
    if (_montoController.text.isNotEmpty) {
      setState(() {
        _montoSeleccionado = null;
        _montoError = null;
      });
    }
  }

  double? _obtenerMontoFinal() {
    final texto = _montoController.text.trim();
    if (texto.isNotEmpty) {
      final monto = int.tryParse(texto);
      if (monto != null && monto >= 1000 && monto <= 50000 && monto % 100 == 0) {
        return monto.toDouble();
      }
    }
    return _montoSeleccionado;
  }

  void _continuarPago() {
    final monto = _obtenerMontoFinal();

    if (monto == null) {
      setState(() => _montoError = 'Selecciona un monto o ingresa uno válido');
      return;
    }

    setState(() => _montoError = null);
    _mostrarConfirmacion(monto);
  }

  void _mostrarConfirmacion(double monto) {
    final saldoFinal = _saldo + monto;
    final textoMonto = _formatearMonto(monto);
    final textoSaldoFinal = _formatearMonto(saldoFinal);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          Icons.account_balance_wallet,
          size: 48,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: const Text('Confirmar recarga'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Vas a recargar',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              textoMonto,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Tu saldo será $textoSaldoFinal',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _procesarPago(monto);
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }

  Future<void> _procesarPago(double monto) async {
    final result = await RecargaService.iniciarRecarga(monto);
    if (!mounted) return;

    if (result['exito'] == true) {
      final linkPago = result['checkout_url'] ?? result['link_pago'];
      if (linkPago != null && linkPago.toString().isNotEmpty) {
        await launchUrl(
          Uri.parse(linkPago),
          mode: LaunchMode.inAppWebView,
        );
        final paymentId = result['payment_id']?.toString();
        if (paymentId != null && paymentId.isNotEmpty) {
          _iniciarVerificacionPago(paymentId);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['mensaje'] ?? 'Recarga iniciada'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      _montoController.clear();
      setState(() {
        _montoSeleccionado = null;
        _montoError = null;
      });
      await _cargarSaldo();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['mensaje'] ?? 'Error al iniciar recarga'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Confirma el pago cada 4 s hasta ~3 min. Los timers no corren con la
  /// Custom Tab en primer plano: se retoman al volver a la app, que es justo
  /// cuando hay que verificar.
  void _iniciarVerificacionPago(String paymentId) {
    _verificacionTimer?.cancel();
    _intentosVerificacion = 0;
    _verificacionTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _intentosVerificacion++;
      if (_intentosVerificacion > 45) {
        timer.cancel();
        _mostrarSnack('Pago pendiente de confirmación', Colors.orange);
        return;
      }
      try {
        final resultado = await RecargaService.verificarPago(paymentId);
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (resultado['exito'] != true) return;
        final estado = resultado['estado'];
        if (estado == 'aprobado') {
          timer.cancel();
          _mostrarSnack('Pago acreditado', Colors.green);
          await _cargarSaldo();
        } else if (estado == 'rechazado' ||
            estado == 'expirado' ||
            estado == 'cancelada') {
          timer.cancel();
          _mostrarSnack('El pago no se completó', Colors.red);
        }
      } catch (_) {
        // Timeout puntual del ApiClient: se reintenta en el siguiente tick.
      }
    });
  }

  void _mostrarSnack(String mensaje, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _recargaTest() async {
    final monto = _obtenerMontoFinal();
    if (monto == null) {
      setState(() => _montoError = 'Selecciona un monto primero');
      return;
    }

    setState(() => _montoError = null);

    final result = await RecargaService.recargaTest(monto);
    if (!mounted) return;

    if (result['exito'] == true) {
      await AuthService.refreshUser();
      await _cargarSaldo();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Recarga test: +\$${monto.toStringAsFixed(0)}'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _montoController.clear();
      setState(() => _montoSeleccionado = null);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['mensaje'] ?? 'Error en recarga test'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recargar Saldo')),
      body: RefreshIndicator(
        onRefresh: _cargarSaldo,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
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
                    const Text(
                      'Saldo Disponible',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            _formatearMonto(_saldo),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ],
                ),
              ),
            ),
            if (_ultimaRecarga != null && _ultimaRecarga! > 0) ...[
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _seleccionarUltimaRecarga,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Repetir última recarga: ${_formatearMonto(_ultimaRecarga!)}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 32),
            Text(
              'Selecciona un monto',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.2,
              children: _montos.map((monto) {
                final seleccionado = _montoSeleccionado == monto;
                return GestureDetector(
                  onTap: () => _seleccionarMonto(monto),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    decoration: BoxDecoration(
                      color: seleccionado
                          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.15)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: seleccionado
                            ? Theme.of(context).colorScheme.primary
                            : Colors.grey.shade400,
                        width: seleccionado ? 2 : 1,
                      ),
                      boxShadow: seleccionado
                          ? [
                              BoxShadow(
                                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : [],
                    ),
                    child: Center(
                      child: Text(
                        _formatearMonto(monto),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal,
                          color: seleccionado
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _montoController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              onChanged: (_) => _onMontoCustomChanged(),
              decoration: InputDecoration(
                hintText: 'Otro monto',
                prefixText: '\$ ',
                errorText: _montoError,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Mínimo \$1.000 • Multiplos de \$100 • Máximo \$50.000',
              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
            if (_obtenerMontoFinal() != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.info_outline, size: 18, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text(
                      'Tu saldo será ${_formatearMonto(_saldo + _obtenerMontoFinal()!)}',
                      style: const TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: _continuarPago,
                icon: const Icon(Icons.payment, size: 24),
                label: const Text(
                  'Continuar con el pago',
                  style: TextStyle(fontSize: 16),
                ),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _recargaTest,
                icon: const Icon(Icons.science, size: 20),
                label: const Text('Recarga Test (sin Fintoc)'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.orange,
                  side: const BorderSide(color: Colors.orange),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatearMonto(double monto) {
    return '\$${monto.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
  }
}
