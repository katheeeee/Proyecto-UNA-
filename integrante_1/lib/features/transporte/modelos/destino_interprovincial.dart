class DestinoInterprovincial {
  final int? id;
  final String provincia;
  final String puntoSalida;
  final String horarios;
  final String descripcion;
  final bool activo;
  final int orden;

  const DestinoInterprovincial({
    this.id,
    required this.provincia,
    this.puntoSalida = '',
    this.horarios = '',
    this.descripcion = '',
    this.activo = true,
    this.orden = 0,
  });

  factory DestinoInterprovincial.fromJson(Map<String, dynamic> json) {
    return DestinoInterprovincial(
      id: (json['id'] as num?)?.toInt(),
      provincia: (json['provincia'] ?? '').toString(),
      puntoSalida: (json['punto_salida'] ?? '').toString(),
      horarios: (json['horarios'] ?? '').toString(),
      descripcion: (json['descripcion'] ?? '').toString(),
      activo: json['activo'] == true || json['activo'] == 1,
      orden: (json['orden'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'provincia': provincia,
    'punto_salida': puntoSalida,
    'horarios': horarios,
    'descripcion': descripcion,
    'activo': activo,
    'orden': orden,
  };
}

class RespuestaInterprovincial {
  final String contacto;
  final List<DestinoInterprovincial> destinos;

  const RespuestaInterprovincial({
    required this.contacto,
    required this.destinos,
  });

  factory RespuestaInterprovincial.fromJson(Map<String, dynamic> json) {
    return RespuestaInterprovincial(
      contacto: (json['contacto'] ?? '').toString(),
      destinos: (json['destinos'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (e) =>
                DestinoInterprovincial.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}
