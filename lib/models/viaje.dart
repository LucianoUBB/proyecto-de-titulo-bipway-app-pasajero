class Viaje {
  final int id;
  final String rutUsuario;
  final int? idRuta;
  final String tokenQr;
  final int tramoSubida;
  final int? tramoBajada;
  final String fechaHoraInicio;
  final String? fechaHoraFin;
  final int edadUsuario;
  final String sexoUsuario;
  final String estado;
  final int nodosRecorridos;

  Viaje({
    required this.id,
    required this.rutUsuario,
    this.idRuta,
    this.tokenQr = '',
    required this.tramoSubida,
    this.tramoBajada,
    required this.fechaHoraInicio,
    this.fechaHoraFin,
    this.edadUsuario = 0,
    this.sexoUsuario = '',
    this.estado = 'en_curso',
    this.nodosRecorridos = 1,
  });

  factory Viaje.fromJson(Map<String, dynamic> json) {
    return Viaje(
      id: json['id'] ?? 0,
      rutUsuario: json['rut_usuario'] ?? json['usuario_rut'] ?? '',
      idRuta: json['id_ruta'] ?? json['ruta_id'],
      tokenQr: json['token_qr'] ?? '',
      tramoSubida: json['tramo_subida'] ?? 0,
      tramoBajada: json['tramo_bajada'],
      fechaHoraInicio: json['fecha_hora_inicio'] ?? json['fecha_hora_subida'] ?? '',
      fechaHoraFin: json['fecha_hora_fin'] ?? json['fecha_hora_bajada'],
      edadUsuario: json['edad_usuario'] ?? 0,
      sexoUsuario: json['sexo_usuario'] ?? '',
      estado: json['estado'] ?? 'en_curso',
      nodosRecorridos: json['nodos_recorridos'] ?? 1,
    );
  }
}
