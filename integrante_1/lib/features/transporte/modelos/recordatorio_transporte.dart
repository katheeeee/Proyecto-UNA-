class RecordatorioTransporte {
  const RecordatorioTransporte({
    required this.id,
    required this.rutaId,
    required this.rutaNombre,
    required this.paraderoNombre,
    required this.dias,
    required this.hora,
    required this.minuto,
    required this.activo,
  });

  final String id;
  final String rutaId;
  final String rutaNombre;
  final String paraderoNombre;
  final List<int> dias;
  final int hora;
  final int minuto;
  final bool activo;

  RecordatorioTransporte copyWith({
    String? rutaId,
    String? rutaNombre,
    String? paraderoNombre,
    List<int>? dias,
    int? hora,
    int? minuto,
    bool? activo,
  }) {
    return RecordatorioTransporte(
      id: id,
      rutaId: rutaId ?? this.rutaId,
      rutaNombre: rutaNombre ?? this.rutaNombre,
      paraderoNombre: paraderoNombre ?? this.paraderoNombre,
      dias: dias ?? this.dias,
      hora: hora ?? this.hora,
      minuto: minuto ?? this.minuto,
      activo: activo ?? this.activo,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'rutaId': rutaId,
      'rutaNombre': rutaNombre,
      'paraderoNombre': paraderoNombre,
      'dias': dias,
      'hora': hora,
      'minuto': minuto,
      'activo': activo,
    };
  }

  factory RecordatorioTransporte.fromJson(Map<String, dynamic> json) {
    final diasRaw = json['dias'];
    return RecordatorioTransporte(
      id: '${json['id'] ?? ''}',
      rutaId: '${json['rutaId'] ?? ''}',
      rutaNombre: '${json['rutaNombre'] ?? ''}',
      paraderoNombre: '${json['paraderoNombre'] ?? ''}',
      dias: diasRaw is List ? diasRaw.map((e) => e is int ? e : int.tryParse('$e') ?? 1).where((e) => e >= 1 && e <= 7).toList() : const [],
      hora: json['hora'] is int ? json['hora'] as int : int.tryParse('${json['hora']}') ?? 6,
      minuto: json['minuto'] is int ? json['minuto'] as int : int.tryParse('${json['minuto']}') ?? 30,
      activo: json['activo'] != false,
    );
  }
}
