class Usuario {
  const Usuario({
    required this.id,
    required this.nombreCompleto,
    required this.correo,
    required this.escuelaProfesional,
    this.codigo = '',
    this.rol = 'estudiante',
    this.modulos = const [],
  });

  final String id;
  final String nombreCompleto;
  final String correo;
  final String escuelaProfesional;
  final String codigo;
  final String rol;
  final List<String> modulos;

  bool get esSuperadmin => rol == 'superadmin' || rol == 'administrador';

  bool get esGestor => esSuperadmin || rol != 'estudiante';

  static const roles = <String, String>{
    'estudiante': 'Estudiante UNA',
    'superadmin': 'Superadministrador',
    'avisos': 'Encargado de avisos',
    'comedor': 'Encargado de comedor',
    'transporte': 'Encargado de transporte',
    'medico': 'Encargado de servicio médico',
    'social': 'Encargado de servicio social',
    'servicios': 'Encargado de servicios',
  };

  String get rolEtiqueta => roles[rol] ?? 'Estudiante UNA';

  bool puedeGestionar(String modulo) =>
      esSuperadmin || rol == modulo || modulos.contains(modulo);

  Usuario copyWith({
    String? id,
    String? nombreCompleto,
    String? correo,
    String? escuelaProfesional,
    String? codigo,
    String? rol,
    List<String>? modulos,
  }) {
    return Usuario(
      id: id ?? this.id,
      nombreCompleto: nombreCompleto ?? this.nombreCompleto,
      correo: correo ?? this.correo,
      escuelaProfesional: escuelaProfesional ?? this.escuelaProfesional,
      codigo: codigo ?? this.codigo,
      rol: rol ?? this.rol,
      modulos: modulos ?? this.modulos,
    );
  }

  factory Usuario.fromJson(Map<String, dynamic> json) {
    final nombre = '${json['nombre'] ?? json['nombre_completo'] ?? ''}';
    final modulosRaw = json['modulos'];
    return Usuario(
      id: '${json['id'] ?? ''}',
      nombreCompleto: nombre,
      correo: '${json['correo'] ?? ''}',
      escuelaProfesional: '${json['escuela_profesional'] ?? ''}',
      codigo: '${json['codigo'] ?? ''}',
      rol: '${json['rol'] ?? 'estudiante'}',
      modulos: modulosRaw is List
          ? modulosRaw.whereType<String>().toList(growable: false)
          : const [],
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
      'modulos': modulos,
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
            other.rol == rol &&
            _mismaLista(other.modulos, modulos);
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
      Object.hashAll(modulos),
    );
  }

  static bool _mismaLista(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
