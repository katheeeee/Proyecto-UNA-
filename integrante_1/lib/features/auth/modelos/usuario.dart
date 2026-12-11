class Usuario {
  const Usuario({
    required this.id,
    required this.nombreCompleto,
    required this.correo,
    required this.escuelaProfesional,
    this.codigo = '',
    this.rol = 'estudiante',
  });

  final String id;
  final String nombreCompleto;
  final String correo;
  final String escuelaProfesional;
  final String codigo;
  final String rol;

  Usuario copyWith({
    String? id,
    String? nombreCompleto,
    String? correo,
    String? escuelaProfesional,
    String? codigo,
    String? rol,
  }) {
    return Usuario(
      id: id ?? this.id,
      nombreCompleto: nombreCompleto ?? this.nombreCompleto,
      correo: correo ?? this.correo,
      escuelaProfesional: escuelaProfesional ?? this.escuelaProfesional,
      codigo: codigo ?? this.codigo,
      rol: rol ?? this.rol,
    );
  }

  factory Usuario.fromJson(Map<String, dynamic> json) {
    final nombre = '${json['nombre'] ?? json['nombre_completo'] ?? ''}';
    return Usuario(
      id: '${json['id'] ?? ''}',
      nombreCompleto: nombre,
      correo: '${json['correo'] ?? ''}',
      escuelaProfesional: '${json['escuela_profesional'] ?? ''}',
      codigo: '${json['codigo'] ?? ''}',
      rol: '${json['rol'] ?? 'estudiante'}',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombreCompleto,
      'correo': correo,
      'escuela_profesional': escuelaProfesional,
      'codigo': codigo,
      'rol': rol,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Usuario &&
            other.id == id &&
            other.nombreCompleto == nombreCompleto &&
            other.correo == correo &&
            other.escuelaProfesional == escuelaProfesional &&
            other.codigo == codigo &&
            other.rol == rol;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      nombreCompleto,
      correo,
      escuelaProfesional,
      codigo,
      rol,
    );
  }
}
