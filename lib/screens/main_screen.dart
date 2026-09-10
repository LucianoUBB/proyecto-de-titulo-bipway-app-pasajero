import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'mi_qr_screen.dart';
import 'historial_screen.dart';
import 'simulacion_screen.dart';
import 'home_chofer_screen.dart';
import 'admin_screen.dart';
import 'reportes_screen.dart';
import '../services/auth_service.dart';
import '../services/nfc_hce_pasajero_service.dart';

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
    // Activar NFC automáticamente para pasajeros
    if (widget.tipoUsuario == 'pasajero') {
      _activarNfcAutomatico();
    }
  }

  Future<void> _activarNfcAutomatico() async {
    final usuario = AuthService.usuario;
    if (usuario == null) return;
    await NfcHcePasajeroService.startEmission(rutUsuario: usuario.rut);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tipoUsuario == 'chofer') {
      return _buildChoferScreen();
    }
    if (widget.tipoUsuario == 'admin') {
      return _buildAdminScreen();
    }
    return _buildPasajeroScreen();
  }

  Widget _buildPasajeroScreen() {
    final screens = [
      const HomeScreen(),
      const MiQrScreen(),
      const HistorialScreen(),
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
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Historial',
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

  Widget _buildChoferScreen() {
    return const HomeChoferScreen();
  }

  Widget _buildAdminScreen() {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Panel Admin'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.dashboard), text: 'Admin'),
              Tab(icon: Icon(Icons.analytics), text: 'Reportes'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            AdminScreen(),
            ReportesScreen(),
          ],
        ),
      ),
    );
  }
}
