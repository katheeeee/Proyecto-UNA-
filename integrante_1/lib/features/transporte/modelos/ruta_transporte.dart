class PuntoRuta {
  const PuntoRuta(this.latitud, this.longitud);

  final double latitud;
  final double longitud;

  factory PuntoRuta.fromJson(Map<String, dynamic> json) {
    return PuntoRuta(
      (json['latitud'] as num).toDouble(),
      (json['longitud'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {'latitud': latitud, 'longitud': longitud};
}

class ParaderoTransporte {
  const ParaderoTransporte({
    required this.orden,
    required this.nombre,
    required this.punto,
  });

  final int orden;
  final String nombre;
  final PuntoRuta punto;

  factory ParaderoTransporte.fromJson(Map<String, dynamic> json) {
    return ParaderoTransporte(
      orden: json['orden'] as int,
      nombre: json['nombre'] as String,
      punto: PuntoRuta.fromJson(json['punto'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() => {
    'orden': orden,
    'nombre': nombre,
    'punto': punto.toJson(),
  };
}

class RutaTransporte {
  const RutaTransporte({
    required this.id,
    required this.etiqueta,
    required this.nombre,
    required this.turno,
    required this.horario,
    required this.color,
    required this.puntos,
    required this.paraderos,
  });

  final String id;
  final String etiqueta;
  final String nombre;
  final String turno;
  final String horario;
  final int color;
  final List<PuntoRuta> puntos;
  final List<ParaderoTransporte> paraderos;

  factory RutaTransporte.fromJson(Map<String, dynamic> json) {
    return RutaTransporte(
      id: json['id'] as String,
      etiqueta: json['etiqueta'] as String,
      nombre: json['nombre'] as String,
      turno: json['turno'] as String,
      horario: json['horario'] as String,
      color: json['color'] as int,
      puntos: (json['puntos'] as List<dynamic>)
          .map((e) => PuntoRuta.fromJson(e as Map<String, dynamic>))
          .toList(),
      paraderos: (json['paraderos'] as List<dynamic>)
          .map((e) => ParaderoTransporte.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'etiqueta': etiqueta,
    'nombre': nombre,
    'turno': turno,
    'horario': horario,
    'color': color,
    'puntos': puntos.map((e) => e.toJson()).toList(),
    'paraderos': paraderos.map((e) => e.toJson()).toList(),
  };
}
