import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/password_validator.dart';
import '../widgets/password_requirements.dart';
import 'login_screen.dart';

/// Recuperación de contraseña en2 pasos:
/// 1) pide el correo (respuesta genérica del backend) y
/// 2) ingresa el código recibido + la contraseña nueva.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _tokenController = TextEditingController();
  final _nuevaController = TextEditingController();
  final _confirmarController = TextEditingController();

  int _paso = 1; //1 = pedir correo, 2 = código + contraseña nueva
  bool _obscureNueva = true;
  bool _obscureConfirmar = true;
  bool _isLoading = false;
  String _mensajeGenerico = '';

  @override
  void dispose() {
    _emailController.dispose();
    _tokenController.dispose();
    _nuevaController.dispose();
    _confirmarController.dispose();
    super.dispose();
  }

  Future<void> _solicitarCodigo() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final resultado = await AuthService.solicitarRecuperacion(
      _emailController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (resultado['exito'] == true) {
      setState(() {
        _mensajeGenerico = resultado['mensaje']?.toString() ??
            'Si el correo está registrado, recibirás un mensaje con el código.';
        _paso = 2;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(resultado['mensaje']?.toString() ?? 'Error al solicitar el código'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _restablecer() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final resultado = await AuthService.restablecerPassword(
      _tokenController.text.trim(),
      _nuevaController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (resultado['exito'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(resultado['mensaje']?.toString() ?? 'Contraseña actualizada'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(resultado['mensaje']?.toString() ?? 'No se pudo restablecer la contraseña'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String? _validarConfirmacion(String? value) {
    if (value == null || value.isEmpty) return 'Confirma tu contraseña';
    if (value != _nuevaController.text) return 'Las contraseñas no coinciden';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_paso == 1 ? 'Olvidé mi contraseña' : 'Restablecer contraseña')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: _paso == 1 ? _buildPaso1() : _buildPaso2(),
          ),
        ),
      ),
    );
  }

  Widget _buildPaso1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Ingresa el correo de tu cuenta y te enviaremos un código para restablecer tu contraseña.',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 24),
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Correo electrónico',
            prefixIcon: Icon(Icons.mail_outline),
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            final email = value?.trim() ?? '';
            if (email.isEmpty) return 'Ingresa tu correo';
            if (!email.contains('@') || !email.contains('.')) return 'Correo inválido';
            return null;
          },
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: _isLoading ? null : _solicitarCodigo,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Enviar código', style: TextStyle(fontSize: 16)),
          ),
        ),
      ],
    );
  }

  Widget _buildPaso2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _mensajeGenerico,
            style: TextStyle(color: Colors.blue.shade900, fontSize: 14),
          ),
        ),
        const SizedBox(height: 24),
        TextFormField(
          controller: _tokenController,
          decoration: const InputDecoration(
            labelText: 'Código recibido por correo',
            prefixIcon: Icon(Icons.pin_outlined),
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) return 'Ingresa el código';
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _nuevaController,
          obscureText: _obscureNueva,
          decoration: InputDecoration(
            labelText: 'Nueva contraseña',
            prefixIcon: const Icon(Icons.lock_reset),
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: Icon(_obscureNueva ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => _obscureNueva = !_obscureNueva),
            ),
          ),
          validator: validarPasswordFuerte,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        PasswordRequirements(controller: _nuevaController),
        const SizedBox(height: 16),
        TextFormField(
          controller: _confirmarController,
          obscureText: _obscureConfirmar,
          decoration: InputDecoration(
            labelText: 'Confirmar nueva contraseña',
            prefixIcon: const Icon(Icons.lock_outline),
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: Icon(_obscureConfirmar ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => _obscureConfirmar = !_obscureConfirmar),
            ),
          ),
          validator: _validarConfirmacion,
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: _isLoading ? null : _restablecer,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Restablecer contraseña', style: TextStyle(fontSize: 16)),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() => _paso = 1),
          child: const Text('Volver a pedir el código'),
        ),
      ],
    );
  }
}
