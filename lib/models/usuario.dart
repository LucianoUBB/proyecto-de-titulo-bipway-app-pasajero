class Usuario {
  final int? userId;
  final String rut;
  final String nombre;
  final String email;
  final String telefono;
  final String sexo;
  final String fechaNacimiento;
  final String tipoUsuario;
  final double saldo;
  final int activo;
  final String fechaRegistro;

  Usuario({
    this.userId,
    required this.rut,
    required this.nombre,
    this.email = '',
    this.telefono = '',
    this.sexo = '',
    this.fechaNacimiento = '',
    this.tipoUsuario = 'pasajero',
    this.saldo = 0.0,
    this.activo = 1,
    this.fechaRegistro = '',
  });

  int get edad {
    if (fechaNacimiento.isEmpty) return 0;
    try {
      final nacimiento = DateTime.parse(fechaNacimiento);
      final hoy = DateTime.now();
      int edad = hoy.year - nacimiento.year;
      if (hoy.month < nacimiento.month ||
          (hoy.month == nacimiento.month && hoy.day < nacimiento.day)) {
        edad--;
      }
      return edad < 0 ? 0 : edad;
    } catch (_) {
      return 0;
    }
  }

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      userId: json['user_id'],
      rut: json['rut'] ?? '',
      nombre: json['nombre'] ?? '',
      email: json['email'] ?? '',
      telefono: json['telefono'] ?? '',
      sexo: json['sexo'] ?? '',
      fechaNacimiento: json['fecha_nacimiento'] ?? '',
      tipoUsuario: json['tipo_usuario'] ?? 'pasajero',
      saldo: (json['saldo'] ?? 0.0).toDouble(),
      activo: json['activo'] ?? 1,
      fechaRegistro: json['fecha_de_registro'] ?? json['fecha_registro'] ?? '',
    );
  }
}
