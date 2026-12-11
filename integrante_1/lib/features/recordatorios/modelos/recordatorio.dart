class Recordatorio {
  const Recordatorio({
    required this.id,
    required this.actividadId,
    required this.actividadTitulo,
    required this.mensaje,
    required this.fechaHora,
    required this.leido,
    required this.enviado,
  });

  final int id;
  final int actividadId;
  final String actividadTitulo;
  final String mensaje;
  final DateTime fechaHora;
  final bool leido;
  final bool enviado;

  factory Recordatorio.fromJson(Map<String, dynamic> json) {
    return Recordatorio(
      id: (json['id'] as num?)?.toInt() ?? 0,
      actividadId: (json['actividad'] as num?)?.toInt() ?? 0,
      actividadTitulo: '${json['actividad_titulo'] ?? ''}',
      mensaje: '${json['mensaje'] ?? ''}',
      fechaHora: DateTime.tryParse('${json['fecha_hora'] ?? ''}')?.toLocal() ?? DateTime.now(),
      leido: json['leido'] == true,
      enviado: json['enviado'] == true,
    );
  }
}
