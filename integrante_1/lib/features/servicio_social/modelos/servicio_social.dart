class HorarioAtencionSocialModel {
  final int? id;
  final int diaSemana;
  final String diaNombre;
  final String horaInicio;
  final String horaFin;

  const HorarioAtencionSocialModel({
    this.id,
    required this.diaSemana,
    required this.diaNombre,
    required this.horaInicio,
    required this.horaFin,
  });

  factory HorarioAtencionSocialModel.fromJson(Map<String, dynamic> json) {
    return HorarioAtencionSocialModel(
      id: (json['id'] as num?)?.toInt(),
      diaSemana: (json['dia_semana'] as num?)?.toInt() ?? 0,
      diaNombre: (json['dia_nombre'] ?? '').toString(),
      horaInicio: (json['hora_inicio'] ?? '').toString(),
      horaFin: (json['hora_fin'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'dia_semana': diaSemana,
    'dia_nombre': diaNombre,
    'hora_inicio': horaInicio,
    'hora_fin': horaFin,
  };
}

class ServicioSocialInfo {
  final int? id;
  final String nombre;
  final String descripcion;
  final String ubicacion;
  final double? latitud;
  final double? longitud;
  final String correo;
  final String telefono;

  const ServicioSocialInfo({
    this.id,
    required this.nombre,
    this.descripcion = '',
    required this.ubicacion,
    this.latitud,
    this.longitud,
    this.correo = '',
    this.telefono = '',
  });

  factory ServicioSocialInfo.fromJson(Map<String, dynamic> json) {
    double? toDouble(Object? v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString());
    }

    return ServicioSocialInfo(
      id: (json['id'] as num?)?.toInt(),
      nombre: (json['nombre'] ?? '').toString(),
      descripcion: (json['descripcion'] ?? '').toString(),
      ubicacion: (json['ubicacion'] ?? '').toString(),
      latitud: toDouble(json['latitud']),
      longitud: toDouble(json['longitud']),
      correo: (json['correo'] ?? '').toString(),
      telefono: (json['telefono'] ?? '').toString(),
    );
  }

  ServicioSocialInfo copyWith({
    int? id,
    String? nombre,
    String? descripcion,
    String? ubicacion,
    double? latitud,
    double? longitud,
    String? correo,
    String? telefono,
  }) {
    return ServicioSocialInfo(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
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
    'descripcion': descripcion,
    'ubicacion': ubicacion,
    'latitud': latitud,
    'longitud': longitud,
    'correo': correo,
    'telefono': telefono,
  };
}

class RespuestaServicioSocial {
  final ServicioSocialInfo? servicio;
  final List<HorarioAtencionSocialModel> horarios;

  const RespuestaServicioSocial({
    required this.servicio,
    required this.horarios,
  });

  factory RespuestaServicioSocial.fromJson(Map<String, dynamic> json) {
    final servicioRaw = json['servicio'];
    return RespuestaServicioSocial(
      servicio: servicioRaw is Map
          ? ServicioSocialInfo.fromJson(Map<String, dynamic>.from(servicioRaw))
          : null,
      horarios: (json['horarios'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (e) => HorarioAtencionSocialModel.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
    );
  }
}
