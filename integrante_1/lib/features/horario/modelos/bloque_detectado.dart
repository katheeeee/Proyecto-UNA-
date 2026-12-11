class BloqueDetectado {
  BloqueDetectado({
    required this.curso,
    this.codigo,
    this.grupo,
    required this.dia,
    required this.horaInicio,
    required this.horaFin,
    this.aula,
    this.confianza = 'media',
  });

  String curso;
  String? codigo;
  String? grupo;
  String dia;
  String horaInicio;
  String horaFin;
  String? aula;
  String confianza;

  factory BloqueDetectado.fromJson(Map<String, dynamic> json) {
    String? limpio(Object? v) {
      if (v == null) return null;
      final t = '$v'.trim();
      if (t.isEmpty || t.toLowerCase() == 'null') return null;
      return t;
    }

    return BloqueDetectado(
      curso: '${json['curso'] ?? ''}'.trim(),
      codigo: limpio(json['codigo']),
      grupo: limpio(json['grupo']),
      dia: '${json['dia'] ?? ''}'.trim(),
      horaInicio: _normalizarHora('${json['hora_inicio'] ?? ''}'),
      horaFin: _normalizarHora('${json['hora_fin'] ?? ''}'),
      aula: limpio(json['aula']),
      confianza: '${json['confianza'] ?? 'media'}'.trim().toLowerCase(),
    );
  }

  Map<String, dynamic> toJson() {
    String? limpio(String? v) {
      if (v == null) return null;
      final t = v.trim();
      return t.isEmpty ? null : t;
    }

    return {
      'curso': curso.trim(),
      'codigo': limpio(codigo),
      'grupo': limpio(grupo),
      'dia': dia,
      'hora_inicio': _normalizarHora(horaInicio),
      'hora_fin': _normalizarHora(horaFin),
      'aula': limpio(aula),
      'confianza': confianza,
    };
  }

  BloqueDetectado copia() {
    return BloqueDetectado(
      curso: curso,
      codigo: codigo,
      grupo: grupo,
      dia: dia,
      horaInicio: horaInicio,
      horaFin: horaFin,
      aula: aula,
      confianza: confianza,
    );
  }

  static String _normalizarHora(String valor) {
    final v = valor.trim();
    final partes = v.split(':');
    if (partes.length >= 2) {
      final h = partes[0].padLeft(2, '0');
      final m = partes[1].padLeft(2, '0');
      return '$h:$m';
    }
    return v;
  }
}

class ResultadoAnalisisHorario {
  const ResultadoAnalisisHorario({
    required this.bloques,
    required this.advertencias,
  });

  final List<BloqueDetectado> bloques;
  final List<String> advertencias;

  factory ResultadoAnalisisHorario.fromJson(Map<String, dynamic> json) {
    final bloques = (json['bloques'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((e) => BloqueDetectado.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final advertencias = (json['advertencias'] as List<dynamic>? ?? const [])
        .map((e) => '$e'.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return ResultadoAnalisisHorario(
      bloques: bloques,
      advertencias: advertencias,
    );
  }
}
