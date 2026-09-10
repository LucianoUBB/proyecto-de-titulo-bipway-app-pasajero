import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/usuario.dart';

class AuthService {
  static String? _token;
  static Usuario? _usuario;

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
    }
  }

  static Future<bool> login(String identificador, String password) async {
    try {
      final isEmail = identificador.contains('@');
      final body = isEmail
          ? {'email': identificador, 'password': password}
          : {'rut': identificador, 'password': password};

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          _token = data['token'];
          _usuario = Usuario.fromJson(data['usuario']);
          await _saveToLocal();
          return true;
        }
      }
      return false;
    } catch (e) {
      return false;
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
        _token = data['token'];
        _usuario = Usuario.fromJson(data['usuario']);
        await _saveToLocal();
        return null;
      }
      return data['mensaje'] ?? 'Error al registrar';
    } catch (e) {
      return 'Error de conexion. Verifica que el backend este corriendo.';
    }
  }

  static Future<void> logout() async {
    _token = null;
    _usuario = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('usuario');
  }

  static Future<void> _saveToLocal() async {
    final prefs = await SharedPreferences.getInstance();
    if (_token != null) await prefs.setString('token', _token!);
    if (_usuario != null) await prefs.setString('usuario', jsonEncode({'rut': _usuario!.rut, 'nombre': _usuario!.nombre, 'email': _usuario!.email, 'tipo_usuario': _usuario!.tipoUsuario, 'saldo': _usuario!.saldo}));
  }

  static Future<Map<String, dynamic>> cambiarPassword(String passwordActual, String passwordNuevo) async {
    try {
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/usuario/password'),
        headers: authHeaders,
        body: jsonEncode({
          'password_actual': passwordActual,
          'password_nuevo': passwordNuevo,
        }),
      ).timeout(const Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'exito': false, 'mensaje': 'Error de conexion'};
    }
  }

  static Future<void> refreshUser() async {
    if (_usuario == null) return;
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/usuario/${_usuario!.rut}'),
        headers: authHeaders,
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['exito'] == true) {
          _usuario = Usuario.fromJson(data['usuario']);
          await _saveToLocal();
        }
      }
    } catch (e) {
      // Error silencioso, no interrumpir al usuario
    }
  }
}
