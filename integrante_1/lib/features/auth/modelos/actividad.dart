enum TipoActividad {
  tarea('tarea'),
  evaluacion('evaluacion'),
  actividad('actividad');

  const TipoActividad(this.valorApi);

  final String valorApi;

  static TipoActividad desdeApi(String valor) {
    return TipoActividad.values.firstWhere(
      (tipo) => tipo.valorApi == valor,
      orElse: () => TipoActividad.tarea,
    );
  }
}

class Actividad {
  const Actividad({
    required this.id,
    required this.titulo,
    required this.curso,
    required this.tipo,
    required this.fechaEntrega,
    required this.completada,
    this.descripcion = '',
  });

  final String id;
  final String titulo;
  final String curso;
  final TipoActividad tipo;
  final DateTime fechaEntrega;
  final bool completada;
  final String descripcion;

  bool get esPendiente => !completada;

  factory Actividad.fromJson(Map<String, dynamic> json) {
    return Actividad(
      id: '${json['id'] ?? ''}',
      titulo: '${json['titulo'] ?? ''}',
      curso: '${json['curso'] ?? ''}',
      tipo: TipoActividad.desdeApi('${json['tipo'] ?? 'tarea'}'),
      fechaEntrega:
          DateTime.tryParse('${json['fecha_entrega'] ?? ''}')?.toLocal() ??
              DateTime.now(),
      completada: json['completada'] == true,
      descripcion: '${json['descripcion'] ?? ''}',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titulo': titulo,
      'curso': curso,
      'tipo': tipo.valorApi,
      'fecha_entrega': fechaEntrega.toIso8601String(),
      'completada': completada,
      'descripcion': descripcion,
    };
  }

  Map<String, dynamic> toJsonCrear() {
    return {
      'titulo': titulo,
      'curso': curso,
      'tipo': tipo.valorApi,
      'fecha_entrega': fechaEntrega.toUtc().toIso8601String(),
      'descripcion': descripcion,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Actividad &&
            other.id == id &&
            other.titulo == titulo &&
            other.curso == curso &&
            other.tipo == tipo &&
            other.fechaEntrega == fechaEntrega &&
            other.completada == completada &&
            other.descripcion == descripcion;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      titulo,
      curso,
      tipo,
      fechaEntrega,
      completada,
      descripcion,
    );
  }
}
