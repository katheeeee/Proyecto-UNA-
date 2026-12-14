class Aviso {
  const Aviso({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.servicioId,
    required this.servicioNombre,
    required this.fechaActualizacion,
    this.imagenUrl,
    this.fechaEvento,
  });

  final int id;
  final String titulo;
  final String mensaje;
  final int servicioId;
  final String servicioNombre;
  final DateTime fechaActualizacion;
  final String? imagenUrl;
  final DateTime? fechaEvento;

  bool get tieneEvento => fechaEvento != null;

  bool get eventoVigente {
    final fecha = fechaEvento;
    return fecha != null && fecha.isAfter(DateTime.now());
  }

  factory Aviso.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final servicioId = json['servicio_id'];
    final fecha = json['fecha_actualizacion'];
    final fechaEvento = json['fecha_evento'];
    final imagen = json['imagen_url'];
    return Aviso(
      id: id is int ? id : int.tryParse('$id') ?? 0,
      titulo: (json['titulo'] ?? '') as String,
      mensaje: (json['mensaje'] ?? '') as String,
      servicioId: servicioId is int ? servicioId : int.tryParse('$servicioId') ?? 0,
      servicioNombre: (json['servicio'] ?? '') as String,
      fechaActualizacion: fecha is String
          ? (DateTime.tryParse(fecha)?.toLocal() ?? DateTime.now())
          : DateTime.now(),
      imagenUrl: imagen is String && imagen.isNotEmpty ? imagen : null,
      fechaEvento: fechaEvento is String
          ? DateTime.tryParse(fechaEvento)?.toLocal()
          : null,
    );
  }
}
