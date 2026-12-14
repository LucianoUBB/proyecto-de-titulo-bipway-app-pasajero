import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/usuario.dart';
import '../screens/login_screen.dart';
import 'api_client.dart';

class AuthService {
  static String? _token;
  static Usuario? _usuario;
  static bool _manejandoSesionExpirada = false;

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static String? get token => _token;
  static Usuario? get usuario => _usuario;
  static bool get isLoggedIn => _token != null;

  static Map<String, String> get authHeaders => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    final userJson = prefs.getString('usuario');
    if (userJson != null) {
      _usuario = Usuario.fromJson(jsonDecode(userJson));
      // Solo pasajeros: se descartan sesiones legadas de chofer/admin
      if (_usuario!.tipoUsuario != 'pasajero') {
        _token = null;
        _usuario = null;
        await prefs.remove('token');
        await prefs.remove('usuario');
      }
    }
  }

  static Future<String?> login(String rut, String password) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/login/pasajero'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'rut': rut, 'password': password}),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['exito'] == true) {
        _token = data['token'];
        _usuario = Usuario.fromJson(data['usuario']);
        await _saveToLocal();
        return null;
      }
      return data['mensaje'] ?? 'Credenciales incorrectas';
    } catch (e) {
      return 'Error de conexión';
    }
  }

  static Future<String?> register({
    required String rut,
    required String nombre,
    required String email,
    required String password,
    String telefono = '',
    String sexo = '',
    String fechaNacimiento = '',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/registro'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'rut': rut,
          'nombre': nombre,
          'email': email,
          'password': password,
          'telefono': telefono,
          'sexo': sexo,
          'fecha_nacimiento': fechaNacimiento,
        }),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      if (response.statusCode == 201 && data['exito'] == true) {
        return null;
      }
      return data['mensaje'] ?? 'Error al registrar';
    } catch (e) {
      return 'Error de conexión. Verifica que el backend este corriendo.';
    }
  }

  /// Logout local + best-effort invalidar session_id en el backend.
  static Future<void> logout() async {
    final tokenAnterior = _token;
    _token = null;
    _usuario = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('usuario');

    if (tokenAnterior != null) {
      try {
        await http.post(
          Uri.parse('${ApiConfig.baseUrl}/api/logout'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $tokenAnterior',
          },
        ).timeout(const Duration(seconds: 5));
      } catch (_) {
        // Best-effort: el token local ya quedó inválido de todas formas
      }
    }
  }

  /// Lee el campo `codigo` de un body 401 del backend (null si no viene).
  static String? codigo401(http.Response response) {
    try {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        final codigo = data['codigo'];
        if (codigo is String) return codigo;
      }
    } catch (_) {
      // Body no-JSON: sin código
    }
    return null;
  }

  static String _mensajeParaSesion(String? codigo) {
    if (codigo == 'sesion_reemplazada') {
      return 'Sesión iniciada en otro dispositivo';
    }
    // token_expirado / token_antiguo / token_invalido / sin código
    return 'Tu sesión expiró. Inicia sesión nuevamente.';
  }

  /// Se llama desde ApiClient cuando el backend responde 401.
  /// [codigo] distingue "otro dispositivo" de una expiración real.
  static Future<void> onSesionExpirada({String? codigo}) async {
    if (_manejandoSesionExpirada) return;
    _manejandoSesionExpirada = true;
    try {
      await logout();
      final estado = navigatorKey.currentState;
      if (estado == null) return;
      final contexto = estado.context;
      if (!contexto.mounted) return;
      ScaffoldMessenger.of(contexto).showSnackBar(
        SnackBar(
          content: Text(_mensajeParaSesion(codigo)),
          backgroundColor: Colors.orange,
        ),
      );
      await estado.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } finally {
      _manejandoSesionExpirada = false;
    }
  }

  static Future<void> _saveToLocal() async {
    final prefs = await SharedPreferences.getInstance();
    if (_token != null) await prefs.setString('token', _token!);
    if (_usuario != null) await prefs.setString('usuario', jsonEncode({'user_id': _usuario!.userId, 'rut': _usuario!.rut, 'nombre': _usuario!.nombre, 'email': _usuario!.email, 'tipo_usuario': _usuario!.tipoUsuario, 'saldo': _usuario!.saldo}));
  }

  static Future<Map<String, dynamic>> cambiarPassword(String passwordActual, String passwordNuevo) async {
    try {
      final response = await ApiClient.put(
        '/api/usuario/password',
        body: {
          'password_actual': passwordActual,
          'password_nuevo': passwordNuevo,
        },
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexión'};
    }
  }

  /// Solicita el código de recuperación por correo (respuesta genérica).
  static Future<Map<String, dynamic>> solicitarRecuperacion(String email) async {
    try {
      final response = await ApiClient.post(
        '/api/recuperar-password',
        body: {'email': email},
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexión'};
    }
  }

  /// Restablece la contraseña con el código recibido por correo.
  static Future<Map<String, dynamic>> restablecerPassword(String token, String passwordNueva) async {
    try {
      final response = await ApiClient.post(
        '/api/restablecer-password',
        body: {'token': token, 'password': passwordNueva},
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexión'};
    }
  }

  /// Actualiza el nombre del pasajero (pantalla 'Mis Datos'),
  /// reconstruye el usuario en memoria y lo persiste en SharedPreferences.
  static Future<Map<String, dynamic>> actualizarNombre(String nombre) async {
    try {
      final response = await ApiClient.put(
        '/api/usuario/perfil',
        body: {'nombre': nombre},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['exito'] == true && _usuario != null) {
        final u = _usuario!;
        _usuario = Usuario(
          userId: u.userId,
          rut: u.rut,
          nombre: nombre,
          email: u.email,
          telefono: u.telefono,
          sexo: u.sexo,
          fechaNacimiento: u.fechaNacimiento,
          tipoUsuario: u.tipoUsuario,
          saldo: u.saldo,
          activo: u.activo,
          fechaRegistro: u.fechaRegistro,
        );
        await _saveToLocal();
      }
      return data;
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexión'};
    }
  }

  static Future<void> refreshUser() async {
    if (_usuario == null) return;
    try {
      final response = await ApiClient.get('/api/usuario/${_usuario!.rut}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          _usuario = Usuario.fromJson(data['usuario']);
          await _saveToLocal();
        }
      }
    } catch (e) {
      // Tolerado: no interrumpir al usuario si falla la actualizacion
      debugPrint('Error al refrescar usuario: $e');
    }
  }

  static Future<Map<String, dynamic>> suspenderCuenta() async {
    try {
      final response = await ApiClient.post('/api/cuenta/suspender');
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['exito'] == true) {
        await logout();
      }
      return data;
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexión'};
    }
  }
}
