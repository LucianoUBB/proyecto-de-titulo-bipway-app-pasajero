import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'mi_qr_screen.dart';
// Historial fuera del menú inferior por decisión: el historial de movimientos vive en la home (MovimientosScreen).
// import 'historial_screen.dart';
import 'simulacion_screen.dart';
// import '../services/auth_service.dart';
// NFC oculto temporalmente — reactivar cuando se implemente bien
// import '../services/nfc_hce_pasajero_service.dart';

class MainScreen extends StatefulWidget {
  final String tipoUsuario;

  const MainScreen({super.key, this.tipoUsuario = 'pasajero'});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // NFC oculto temporalmente — reactivar cuando se implemente bien
    // Activar NFC automáticamente para pasajeros
    // if (widget.tipoUsuario == 'pasajero') {
    //   _activarNfcAutomatico();
    // }
  }

  // NFC oculto temporalmente — reactivar cuando se implemente bien
  // Future<void> _activarNfcAutomatico() async {
  //   final usuario = AuthService.usuario;
  //   if (usuario == null || usuario.userId == null) return;
  //   await NfcHcePasajeroService.startEmission(userId: usuario.userId!);
  // }

  @override
  Widget build(BuildContext context) {
    final screens = [
      const HomeScreen(),
      const MiQrScreen(),
      // Historial fuera del menú inferior por decisión (vive en la home / MovimientosScreen)
      // const HistorialScreen(),
      const SimulacionScreen(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Billetera',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_2_outlined),
            selectedIcon: Icon(Icons.qr_code_2),
            label: 'Mi QR',
          ),
          NavigationDestination(
            icon: Icon(Icons.science_outlined),
            selectedIcon: Icon(Icons.science),
            label: 'Simular',
          ),
        ],
      ),
    );
  }
}
