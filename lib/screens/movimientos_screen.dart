import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/movimiento_service.dart';

class MovimientosScreen extends StatefulWidget {
  const MovimientosScreen({super.key});

  @override
  State<MovimientosScreen> createState() => _MovimientosScreenState();
}

class _MovimientosScreenState extends State<MovimientosScreen> {
  List<Map<String, dynamic>> _movimientos = [];
  List<Map<String, dynamic>> _movimientosFiltrados = [];
  bool _isLoading = true;
  DateTime? _fechaInicio;
  DateTime? _fechaFin;

  @override
  void initState() {
    super.initState();
    _cargarMovimientos();
  }

  Future<void> _cargarMovimientos() async {
    setState(() => _isLoading = true);
    try {
      _movimientos = await MovimientoService.obtenerTodosMovimientos();
      _filtrarMovimientos();
    } catch (e) {
      // Se muestran los movimientos ya cargados (o vacio) si algo falla
      debugPrint('Error al cargar movimientos: $e');
    }
    setState(() => _isLoading = false);
  }

  void _filtrarMovimientos() {
    if (_fechaInicio == null && _fechaFin == null) {
      _movimientosFiltrados = List.from(_movimientos);
      return;
    }

    _movimientosFiltrados = _movimientos.where((m) {
      final fecha = m['fecha'] ?? '';
      if (fecha.isEmpty) return false;

      try {
        final dt = DateTime.parse(fecha);
        if (_fechaInicio != null && dt.isBefore(_fechaInicio!)) return false;
        if (_fechaFin != null && dt.isAfter(_fechaFin!.add(const Duration(days: 1)))) return false;
        return true;
      } catch (e) {
        return false;
      }
    }).toList();
  }

  Future<void> _seleccionarFecha(bool esInicio) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: esInicio ? (_fechaInicio ?? DateTime.now()) : (_fechaFin ?? DateTime.now()),
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );

    if (fecha != null) {
      setState(() {
        if (esInicio) {
          _fechaInicio = fecha;
        } else {
          _fechaFin = fecha;
        }
        _filtrarMovimientos();
      });
    }
  }

  void _limpiarFiltros() {
    setState(() {
      _fechaInicio = null;
      _fechaFin = null;
      _filtrarMovimientos();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Movimientos de saldo'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          _buildFiltros(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _movimientosFiltrados.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.receipt_long, size: 64, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            Text(
                              'Sin movimientos',
                              style: TextStyle(color: Colors.grey[500], fontSize: 18),
                            ),
                            if (_fechaInicio != null || _fechaFin != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Intenta cambiar el rango de fechas',
                                style: TextStyle(color: Colors.grey[400], fontSize: 14),
                              ),
                            ],
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _movimientosFiltrados.length,
                        itemBuilder: (context, index) {
                          return _buildMovimientoCard(_movimientosFiltrados[index]);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltros() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _fechaButton(
                  label: 'Desde',
                  fecha: _fechaInicio,
                  onTap: () => _seleccionarFecha(true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _fechaButton(
                  label: 'Hasta',
                  fecha: _fechaFin,
                  onTap: () => _seleccionarFecha(false),
                ),
              ),
              const SizedBox(width: 12),
              if (_fechaInicio != null || _fechaFin != null)
                IconButton(
                  onPressed: _limpiarFiltros,
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  tooltip: 'Limpiar filtros',
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_movimientosFiltrados.length} movimientos',
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
              Text(
                _calcularTotal(),
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _calcularTotal() {
    double total = 0;
    for (final m in _movimientosFiltrados) {
      final monto = (m['monto'] ?? 0).toDouble();
      if (m['color'] == 'verde') {
        total += monto;
      } else {
        total -= monto;
      }
    }
    return 'Total: ${total >= 0 ? '+' : ''}\$${total.toStringAsFixed(0)}';
  }

  Widget _fechaButton({
    required String label,
    required DateTime? fecha,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 8),
            Text(
              fecha != null ? DateFormat('dd/MM/yyyy').format(fecha) : label,
              style: TextStyle(
                color: fecha != null ? Colors.black : Colors.grey[500],
                fontSize: 14,
              ),
            ),
          ],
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
        fechaFormateada = DateFormat('dd/MM/yyyy HH:mm').format(dt);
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
}
