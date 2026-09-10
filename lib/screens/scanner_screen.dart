import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/viaje_service.dart';
import '../services/gps_service.dart';
import '../services/auth_service.dart';
import '../services/nfc_service.dart';
import 'viaje_activo_screen.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  MobileScannerController? _cameraController;
  bool _isInitialized = false;
  String? _error;
  bool _isProcessing = false;
  bool _hasViajeActivo = false;
  bool _nfcAvailable = false;
  bool _showQrFallback = false;
  bool _nfcReading = false;
  String _selectedMethod = 'nfc'; // 'qr', 'nfc', 'usb'

  @override
  void initState() {
    super.initState();
    _verificarViajeActivo();
    _verificarNfc();
    // Inicializar cámara automáticamente para subida
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_hasViajeActivo) {
        _initCamera();
      }
    });
  }

  Future<void> _verificarViajeActivo() async {
    try {
      final viaje = await ViajeService.viajeActivo();
      setState(() => _hasViajeActivo = viaje != null);
    } catch (e) {
      setState(() => _hasViajeActivo = false);
    }
  }

  Future<void> _verificarNfc() async {
    final disponible = await NfcService.isNfcAvailable();
    if (mounted) {
      setState(() {
        _nfcAvailable = disponible;
        if (!disponible) _selectedMethod = 'qr';
      });
    }
  }

  Future<void> _initCamera() async {
    try {
      // Verificar permiso de cámara
      final status = await Permission.camera.status;
      if (status.isDenied) {
        final result = await Permission.camera.request();
        if (!result.isGranted) {
          if (mounted) {
            setState(() => _error = 'Permiso de cámara denegado');
          }
          return;
        }
      }
      if (status.isPermanentlyDenied) {
        if (mounted) {
          setState(() => _error = 'Permiso de cámara denegado permanentemente. Ve a Ajustes.');
        }
        return;
      }

      // Esperar a que el widget esté listo
      await Future.delayed(const Duration(milliseconds: 800));

      // En Xiaomi/HyperOS, usar start:false y dejar que MobileScanner inicie solo
      _cameraController = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: CameraFacing.back,
      );

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    NfcService.stopSession();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;

    final barcode = capture.barcodes.firstOrNull;
    if (barcode != null && barcode.rawValue != null) {
      final qrData = barcode.rawValue!;
      setState(() => _isProcessing = true);
      _cameraController?.stop();

      if (_hasViajeActivo) {
        _confirmarBajada(qrData: qrData, metodo: 'QR');
      } else {
        _confirmarSubida(qrData);
      }
    }
  }

  void _confirmarSubida(String qrData) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.directions_bus, size: 48, color: Color(0xFF1565C0)),
        title: const Text('Confirmar Subida'),
        content: Text('¿Registrar inicio de viaje?\n\nBus: $qrData'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _isProcessing = false);
              _cameraController?.start();
            },
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _registrarSubida(qrData);
            },
            child: const Text('Confirmar Subida'),
          ),
        ],
      ),
    );
  }

  void _confirmarBajada({String? qrData, Map<String, dynamic>? nfcData, required String metodo}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.assignment_turned_in, size: 48, color: Colors.orange),
        title: const Text('Confirmar Bajada'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Se detectó tu salida del vehículo.'),
            const SizedBox(height: 8),
            Text('Metodo: $metodo', style: TextStyle(
              color: metodo == 'NFC' ? Colors.green[700] : Colors.blue[700],
              fontWeight: FontWeight.bold,
            )),
            const SizedBox(height: 8),
            const Text('La tarifa se calculará según el tramo recorrido.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _isProcessing = false);
              _cameraController?.start();
            },
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () {
              Navigator.pop(context);
              _registrarBajada();
            },
            child: const Text('Confirmar Bajada'),
          ),
        ],
      ),
    );
  }

  Future<void> _registrarSubida(String qrData) async {
    setState(() => _isProcessing = true);

    try {
      final posicion = await GpsService.obtenerUbicacion();

      final resultado = await ViajeService.registrarSubida(
        tokenQr: qrData,
        latitud: posicion.latitude,
        longitud: posicion.longitude,
      );

      if (!mounted) return;

      if (resultado['exito'] == true) {
        setState(() => _hasViajeActivo = true);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Subida registrada. Tramo #${resultado['tramo_subida']}'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );

        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ViajeActivoScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resultado['mensaje'] ?? 'Error al registrar subida'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
        // Reiniciar cámara para permitir otro intento
        setState(() => _isProcessing = false);
        _cameraController?.start();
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
      // Reiniciar cámara en caso de error
      setState(() => _isProcessing = false);
      _cameraController?.start();
    }

    setState(() => _isProcessing = false);
  }

  Future<void> _registrarBajada() async {
    setState(() => _isProcessing = true);

    try {
      final posicion = await GpsService.obtenerUbicacion();

      final resultado = await ViajeService.registrarBajada(
        latitud: posicion.latitude,
        longitud: posicion.longitude,
      );

      if (!mounted) return;

      if (resultado['exito'] == true) {
        setState(() => _hasViajeActivo = false);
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
                _resumenRow('Tramos', '${resultado['tramos_recorridos']}'),
                _resumenRow('Tarifa', '\$${resultado['tarifa']}'),
                _resumenRow('Saldo anterior', '\$${resultado['saldo_anterior']}'),
                _resumenRow('Saldo nuevo', '\$${resultado['saldo_nuevo']}'),
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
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
        // Reiniciar cámara para permitir otro intento
        setState(() => _isProcessing = false);
        _cameraController?.start();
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
      // Reiniciar cámara en caso de error
      setState(() => _isProcessing = false);
      _cameraController?.start();
    }

    setState(() => _isProcessing = false);
  }

  Future<void> _intentarNfc() async {
    setState(() {
      _nfcReading = true;
      _isProcessing = true;
    });

    try {
      final nfcData = await NfcService.readNfcTag();

      if (!mounted) return;

      if (nfcData != null && nfcData['exito'] == true) {
        _confirmarBajada(nfcData: nfcData, metodo: 'NFC');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se detectó tag NFC. Intenta de nuevo o usa otro metodo.'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error NFC: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    setState(() {
      _nfcReading = false;
      _isProcessing = false;
    });
  }

  Future<void> _iniciarEmulacionNfc() async {
    setState(() {
      _nfcReading = true;
      _isProcessing = true;
    });

    try {
      final usuario = AuthService.usuario;
      if (usuario == null) return;

      await NfcService.startTagEmulation(
        busId: 0, // Se detectara por la tablet
        direccion: 'IDA',
        rutUsuario: usuario.rut,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('NFC activo. Acerca tu telefono a la tablet o lector USB.'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al activar NFC: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    setState(() {
      _nfcReading = false;
      _isProcessing = false;
    });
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_hasViajeActivo ? 'Registrar Bajada' : 'Escanear QR'),
        leading: Icon(_hasViajeActivo ? Icons.nfc : Icons.qr_code_2),
      ),
      body: _hasViajeActivo ? _buildBajadaView() : _buildSubidaView(),
    );
  }

  // Vista para SUBIDA (QR scan normal)
  Widget _buildSubidaView() {
    return Column(
      children: [
        Expanded(child: _buildCameraView()),
        _buildBottomInfo(),
      ],
    );
  }

  // Vista para BAJADA (3 opciones)
  Widget _buildBajadaView() {
    if (_showQrFallback) {
      return Column(
        children: [
          Expanded(child: _buildCameraView()),
          _buildQrFallbackInfo(),
        ],
      );
    }

    return Column(
      children: [
        Expanded(child: _buildMetodoSelection()),
        _buildMetodoBottomInfo(),
      ],
    );
  }

  Widget _buildMetodoSelection() {
    return Container(
      color: Colors.grey[100],
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Icon(Icons.directions_bus, size: 80, color: Color(0xFF1565C0)),
            const SizedBox(height: 16),
            const Text(
              'Viaje en curso',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Selecciona como quieres registrar tu bajada',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
            const SizedBox(height: 32),

            // Opcion 1: Full QR
            _buildMetodoCard(
              icon: Icons.qr_code_2,
              title: 'Escanear QR',
              subtitle: 'Escanea el codigo QR del chofer',
              color: Colors.blue,
              onTap: () {
                setState(() {
                  _showQrFallback = true;
                  _initCamera();
                });
              },
            ),
            const SizedBox(height: 16),

            // Opcion 2: NFC con tablet
            if (_nfcAvailable)
              _buildMetodoCard(
                icon: Icons.nfc,
                title: 'NFC con Tablet',
                subtitle: 'Acerca tu telefono a la tablet del bus',
                color: Colors.green,
                onTap: _intentarNfc,
              ),
            if (_nfcAvailable) const SizedBox(height: 16),

            // Opcion 3: NFC tag USB
            if (_nfcAvailable)
              _buildMetodoCard(
                icon: Icons.usb,
                title: 'NFC Tag USB',
                subtitle: 'Acerca tu telefono al lector USB del bus',
                color: Colors.purple,
                onTap: _iniciarEmulacionNfc,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetodoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: _isProcessing ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 32, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetodoBottomInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(13),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_nfcReading)
            const Column(
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text(
                  'Esperando lectura NFC...',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            )
          else
            Text(
              'Tu viaje se cerrara automaticamente al registrar la bajada',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
            ),
        ],
      ),
    );
  }

  Widget _buildQrFallbackInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(13),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.qr_code_scanner, size: 48, color: Colors.orange),
          const SizedBox(height: 12),
          const Text(
            'Escanear QR para Bajar',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Apunta al código QR del chofer.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[500], fontSize: 14),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              setState(() => _showQrFallback = false);
              _cameraController?.dispose();
              _cameraController = null;
              _isInitialized = false;
            },
            child: const Text('Volver a opciones'),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraView() {
    if (_error != null) {
      return Stack(
        alignment: Alignment.center,
        children: [
          Container(color: Colors.grey[900]),
          Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).colorScheme.primary, width: 3),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          Positioned(
            bottom: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Apunta al código QR del chofer',
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ),
        ],
      );
    }

    if (!_isInitialized || _cameraController == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: MobileScanner(controller: _cameraController!, onDetect: _onDetect),
        ),
        Container(
          width: 250,
          height: 250,
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.primary, width: 3),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        if (_isProcessing)
          Container(
            color: Colors.black54,
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 16),
                  Text(
                    'Procesando...',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBottomInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(13),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.qr_code_scanner, size: 48, color: Color(0xFF1565C0)),
          const SizedBox(height: 12),
          const Text(
            'Escanear QR para Subir',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Solicita al chofer que muestre el código QR en la tablet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[500], fontSize: 14),
          ),
        ],
      ),
    );
  }
}
