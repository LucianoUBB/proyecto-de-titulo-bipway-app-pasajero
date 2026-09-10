import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import 'main_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingPage> _pages = [
    _OnboardingPage(
      icon: Icons.directions_bus,
      title: 'Bienvenido a BipWay',
      subtitle: 'Tu billetera digital para el transporte interurbano',
      description: 'Paga tu pasaje de bus de forma rapida y segura, sin necesidad de efectivo.',
      color: const Color(0xFF1565C0),
    ),
    _OnboardingPage(
      icon: Icons.account_balance_wallet,
      title: 'Recarga tu Billetera',
      subtitle: 'Agrega saldo cuando quieras',
      description: 'Recarga desde \$1.000 hasta \$100.000 usando transferencia bancaria segura.',
      color: const Color(0xFF2E7D32),
    ),
    _OnboardingPage(
      icon: Icons.qr_code_scanner,
      title: 'Escanea al Subir',
      subtitle: 'Check-in con un solo escaneo',
      description: 'Al subir al bus, escanea el codigo QR que muestra el chofer en la tablet.',
      color: const Color(0xFFE65100),
    ),
    _OnboardingPage(
      icon: Icons.nfc,
      title: 'NFC al Bajar',
      subtitle: 'Check-out sin tocar nada',
      description: 'Al bajar, acerca tu telefono al tag NFC del bus. Si no tienes NFC, escanea el QR de respaldo.',
      color: const Color(0xFF6A1B9A),
    ),
    _OnboardingPage(
      icon: Icons.receipt_long,
      title: 'Tu Historial',
      subtitle: 'Control total de tus viajes',
      description: 'Consulta tus viajes, recargas y saldo en cualquier momento.',
      color: const Color(0xFF00838F),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);

    if (!mounted) return;

    // Ir al home (el usuario ya esta logueado)
    final tipo = AuthService.usuario?.tipoUsuario ?? 'pasajero';
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => MainScreen(tipoUsuario: tipo)),
    );
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _completeOnboarding,
                child: const Text('Saltar', style: TextStyle(fontSize: 16)),
              ),
            ),

            // Page view
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Icon
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: page.color.withAlpha(25),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(page.icon, size: 64, color: page.color),
                        ),
                        const SizedBox(height: 40),

                        // Title
                        Text(
                          page.title,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),

                        // Subtitle
                        Text(
                          page.subtitle,
                          style: TextStyle(
                            fontSize: 18,
                            color: page.color,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),

                        // Description
                        Text(
                          page.description,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Page indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (index) => Container(
                  width: _currentPage == index ? 24 : 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: _currentPage == index
                        ? _pages[_currentPage].color
                        : Colors.grey[300],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Navigation buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back button
                  if (_currentPage > 0)
                    TextButton.icon(
                      onPressed: _previousPage,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Atras'),
                    )
                  else
                    const SizedBox(width: 100),

                  // Next/Finish button
                  FilledButton.icon(
                    onPressed: _nextPage,
                    icon: Icon(_currentPage == _pages.length - 1
                        ? Icons.check
                        : Icons.arrow_forward),
                    label: Text(
                      _currentPage == _pages.length - 1
                          ? 'Comenzar'
                          : 'Siguiente',
                      style: const TextStyle(fontSize: 16),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage {
  final IconData icon;
  final String title;
  final String subtitle;
  final String description;
  final Color color;

  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.color,
  });
}
