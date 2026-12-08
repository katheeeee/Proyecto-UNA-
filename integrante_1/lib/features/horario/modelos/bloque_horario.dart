class BloqueHorario {
  const BloqueHorario({
    required this.id,
    required this.curso,
    required this.aula,
    required this.docente,
    required this.dia,
    required this.horaInicio,
    required this.horaFin,
  });

  final int id;
  final String curso;
  final String aula;
  final String docente;
  final String dia;
  final String horaInicio;
  final String horaFin;

  factory BloqueHorario.fromJson(Map<String, dynamic> json) {
    return BloqueHorario(
      id: (json['id'] as num?)?.toInt() ?? 0,
      curso: '${json['curso'] ?? ''}',
      aula: '${json['aula'] ?? ''}',
      docente: '${json['docente'] ?? ''}',
      dia: '${json['dia'] ?? ''}',
      horaInicio: _normalizarHora('${json['hora_inicio'] ?? ''}'),
      horaFin: _normalizarHora('${json['hora_fin'] ?? ''}'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'curso': curso,
      'aula': aula,
      'docente': docente,
      'dia': dia,
      'hora_inicio': _normalizarHora(horaInicio),
      'hora_fin': _normalizarHora(horaFin),
    };
  }

  Map<String, dynamic> toJsonCrear() {
    return {
      'curso': curso,
      'aula': aula,
      'docente': docente,
      'dia': dia,
      'hora_inicio': _normalizarHora(horaInicio),
      'hora_fin': _normalizarHora(horaFin),
    };
  }

  static String _normalizarHora(String valor) {
    final partes = valor.split(':');
    if (partes.length >= 2) {
      final h = partes[0].padLeft(2, '0');
      final m = partes[1].padLeft(2, '0');
      return '$h:$m';
    }
    return valor;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is BloqueHorario &&
            other.id == id &&
            other.curso == curso &&
            other.aula == aula &&
            other.docente == docente &&
            other.dia == dia &&
            other.horaInicio == horaInicio &&
            other.horaFin == horaFin;
  }

  @override
  int get hashCode {
    return Object.hash(id, curso, aula, docente, dia, horaInicio, horaFin);
  }
}
