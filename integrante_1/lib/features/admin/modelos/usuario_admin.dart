class UsuarioAdmin {
  const UsuarioAdmin({
    required this.id,
    required this.correo,
    required this.nombre,
    required this.rol,
    required this.activo,
    required this.escuelaProfesional,
    required this.codigo,
    this.fechaRegistro,
  });

  final int id;
  final String correo;
  final String nombre;
  final String rol;
  final bool activo;
  final String escuelaProfesional;
  final String codigo;
  final DateTime? fechaRegistro;

  static const roles = <String, String>{
    'estudiante': 'Estudiante',
    'superadmin': 'Superadministrador',
    'avisos': 'Encargado de avisos',
    'comedor': 'Encargado de comedor',
    'transporte': 'Encargado de transporte',
    'medico': 'Encargado de servicio médico',
    'social': 'Encargado de servicio social',
    'servicios': 'Encargado de servicios',
  };

  bool get esSuperadmin => rol == 'superadmin' || rol == 'administrador';

  bool get esGestor => rol != 'estudiante';

  String get rolEtiqueta => roles[rol] ?? rol;

  factory UsuarioAdmin.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final fecha = json['fecha_registro'];
    return UsuarioAdmin(
      id: id is int ? id : int.tryParse('$id') ?? 0,
      correo: (json['correo'] ?? '') as String,
      nombre: (json['nombre'] ?? '') as String,
      rol: (json['rol'] ?? 'estudiante') as String,
      activo: json['activo'] == true,
      escuelaProfesional: (json['escuela_profesional'] ?? '') as String,
      codigo: (json['codigo'] ?? '') as String,
      fechaRegistro: fecha is String ? DateTime.tryParse(fecha)?.toLocal() : null,
    );
  }
}
