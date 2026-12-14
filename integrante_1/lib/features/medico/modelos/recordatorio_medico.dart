class RecordatorioMedico {
  const RecordatorioMedico({
    required this.id,
    required this.servicio, 
    required this.tipo, 
    required this.fechaHora,
    required this.diaSemana,
    required this.hora,
    required this.minuto,
    required this.nota,
    required this.activo,
  });

  final String id;
  final String servicio;
  final String tipo;
  final DateTime? fechaHora;
  final int? diaSemana;
  final int hora;
  final int minuto;
  final String nota;
  final bool activo;

  RecordatorioMedico copyWith({bool? activo, DateTime? fechaHora, int? diaSemana, int? hora, int? minuto, String? nota}) {
    return RecordatorioMedico(
      id: id,
      servicio: servicio,
      tipo: tipo,
      fechaHora: fechaHora ?? this.fechaHora,
      diaSemana: diaSemana ?? this.diaSemana,
      hora: hora ?? this.hora,
      minuto: minuto ?? this.minuto,
      nota: nota ?? this.nota,
      activo: activo ?? this.activo,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'servicio': servicio,
    'tipo': tipo,
    'fechaHora': fechaHora?.toIso8601String(),
    'diaSemana': diaSemana,
    'hora': hora,
    'minuto': minuto,
    'nota': nota,
    'activo': activo,
  };

  factory RecordatorioMedico.fromJson(Map<String, dynamic> json) {
    DateTime? fh;
    final raw = json['fechaHora'];
    if (raw is String && raw.isNotEmpty) fh = DateTime.tryParse(raw);
    int? asInt(Object? v) => v is int ? v : int.tryParse('$v');
    return RecordatorioMedico(
      id: '${json['id'] ?? ''}',
      servicio: '${json['servicio'] ?? 'medico'}',
      tipo: '${json['tipo'] ?? 'puntual'}',
      fechaHora: fh,
      diaSemana: asInt(json['diaSemana']),
      hora: asInt(json['hora']) ?? 8,
      minuto: asInt(json['minuto']) ?? 0,
      nota: '${json['nota'] ?? ''}',
      activo: json['activo'] != false,
    );
  }
}
