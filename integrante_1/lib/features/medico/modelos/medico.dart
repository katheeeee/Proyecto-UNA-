class HorarioAtencionMedica {
  final int? id;
  final int diaSemana;
  final String diaNombre;
  final String horaInicio;
  final String horaFin;
  final int? especialidadId;

  const HorarioAtencionMedica({
    this.id,
    required this.diaSemana,
    required this.diaNombre,
    required this.horaInicio,
    required this.horaFin,
    this.especialidadId,
  });

  factory HorarioAtencionMedica.fromJson(Map<String, dynamic> json) {
    return HorarioAtencionMedica(
      id: (json['id'] as num?)?.toInt(),
      diaSemana: (json['dia_semana'] as num?)?.toInt() ?? 0,
      diaNombre: (json['dia_nombre'] ?? '').toString(),
      horaInicio: (json['hora_inicio'] ?? '').toString(),
      horaFin: (json['hora_fin'] ?? '').toString(),
      especialidadId: (json['especialidad'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'dia_semana': diaSemana,
    'dia_nombre': diaNombre,
    'hora_inicio': horaInicio,
    'hora_fin': horaFin,
    'especialidad': especialidadId,
  };
}

class EspecialidadMedica {
  final int? id;
  final String nombre;
  final String descripcion;
  final String icono;
  final int orden;
  final List<HorarioAtencionMedica> horarios;

  const EspecialidadMedica({
    this.id,
    required this.nombre,
    this.descripcion = '',
    this.icono = 'medical_services',
    this.orden = 0,
    this.horarios = const [],
  });

  factory EspecialidadMedica.fromJson(Map<String, dynamic> json) {
    final horariosRaw = json['horarios'];
    return EspecialidadMedica(
      id: (json['id'] as num?)?.toInt(),
      nombre: (json['nombre'] ?? '').toString(),
      descripcion: (json['descripcion'] ?? '').toString(),
      icono: (json['icono'] ?? 'medical_services').toString(),
      orden: (json['orden'] as num?)?.toInt() ?? 0,
      horarios: horariosRaw is List
          ? horariosRaw
                .whereType<Map>()
                .map(
                  (e) => HorarioAtencionMedica.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
    );
  }

  EspecialidadMedica copyWith({
    int? id,
    String? nombre,
    String? descripcion,
    String? icono,
    int? orden,
    List<HorarioAtencionMedica>? horarios,
  }) {
    return EspecialidadMedica(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      icono: icono ?? this.icono,
      orden: orden ?? this.orden,
      horarios: horarios ?? this.horarios,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'descripcion': descripcion,
    'icono': icono,
    'orden': orden,
    'horarios': horarios.map((e) => e.toJson()).toList(),
  };
}

class ServicioMedicoInfo {
  final int? id;
  final String nombre;
  final String ubicacion;
  final double? latitud;
  final double? longitud;
  final String correo;
  final String telefono;

  const ServicioMedicoInfo({
    this.id,
    required this.nombre,
    required this.ubicacion,
    this.latitud,
    this.longitud,
    this.correo = '',
    this.telefono = '',
  });

  factory ServicioMedicoInfo.fromJson(Map<String, dynamic> json) {
    double? toDouble(Object? v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString());
    }

    return ServicioMedicoInfo(
      id: (json['id'] as num?)?.toInt(),
      nombre: (json['nombre'] ?? '').toString(),
      ubicacion: (json['ubicacion'] ?? '').toString(),
      latitud: toDouble(json['latitud']),
      longitud: toDouble(json['longitud']),
      correo: (json['correo'] ?? '').toString(),
      telefono: (json['telefono'] ?? '').toString(),
    );
  }

  ServicioMedicoInfo copyWith({
    int? id,
    String? nombre,
    String? ubicacion,
    double? latitud,
    double? longitud,
    String? correo,
    String? telefono,
  }) {
    return ServicioMedicoInfo(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      ubicacion: ubicacion ?? this.ubicacion,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      correo: correo ?? this.correo,
      telefono: telefono ?? this.telefono,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'ubicacion': ubicacion,
    'latitud': latitud,
    'longitud': longitud,
    'correo': correo,
    'telefono': telefono,
  };
}

class RespuestaMedico {
  final ServicioMedicoInfo? servicio;
  final List<HorarioAtencionMedica> horarios;
  final List<EspecialidadMedica> especialidades;

  const RespuestaMedico({
    required this.servicio,
    required this.horarios,
    required this.especialidades,
  });

  factory RespuestaMedico.fromJson(Map<String, dynamic> json) {
    final servicioRaw = json['servicio'];
    return RespuestaMedico(
      servicio: servicioRaw is Map
          ? ServicioMedicoInfo.fromJson(Map<String, dynamic>.from(servicioRaw))
          : null,
      horarios: (json['horarios'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (e) => HorarioAtencionMedica.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      especialidades: (json['especialidades'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => EspecialidadMedica.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
