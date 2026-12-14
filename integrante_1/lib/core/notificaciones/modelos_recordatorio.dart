enum TipoOrigenRecordatorio { actividad, clase, transporte, comedor, medico, servicioSocial }

enum ReglaRecordatorio {
  unDiaAntes,
  dosHorasAntes,
  tresDiasAntes,
  unaHoraAntes,
  cincoMinutosAntes,
  alVencer,
  vencida,
  salidaCincoMinutosAntes,
  salidaHora,
  aperturaCincoMinutosAntes,
  apertura,
  citaCincoMinutosAntes,
  citaHora,
  diezMinutosAntes,
}

enum EstadoRecordatorio { programado, enviado, cancelado }

class RecordatorioLocal {
  const RecordatorioLocal({
    required this.id,
    required this.tipoOrigen,
    required this.origenId,
    required this.regla,
    required this.momento,
    required this.titulo,
    required this.cuerpo,
    required this.estado,
  });

  final int id;
  final TipoOrigenRecordatorio tipoOrigen;
  final String origenId;
  final ReglaRecordatorio regla;
  final DateTime momento;
  final String titulo;
  final String cuerpo;
  final EstadoRecordatorio estado;

  String get clave => '${tipoOrigen.name}|$origenId|${regla.name}';

  RecordatorioLocal copyWith({
    DateTime? momento,
    String? titulo,
    String? cuerpo,
    EstadoRecordatorio? estado,
  }) {
    return RecordatorioLocal(
      id: id,
      tipoOrigen: tipoOrigen,
      origenId: origenId,
      regla: regla,
      momento: momento ?? this.momento,
      titulo: titulo ?? this.titulo,
      cuerpo: cuerpo ?? this.cuerpo,
      estado: estado ?? this.estado,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tipoOrigen': tipoOrigen.name,
      'origenId': origenId,
      'regla': regla.name,
      'momento': momento.toIso8601String(),
      'titulo': titulo,
      'cuerpo': cuerpo,
      'estado': estado.name,
    };
  }

  static RecordatorioLocal? fromJson(Map<String, dynamic> json) {
    final tipo = _tipoDesde(json['tipoOrigen']);
    final regla = _reglaDesde(json['regla']);
    final estado = _estadoDesde(json['estado']);
    final momento = DateTime.tryParse('${json['momento'] ?? ''}');
    final id = json['id'];
    final origenId = json['origenId'];
    if (tipo == null || regla == null || estado == null || momento == null) {
      return null;
    }
    return RecordatorioLocal(
      id: id is int ? id : int.tryParse('$id') ?? 0,
      tipoOrigen: tipo,
      origenId: '$origenId',
      regla: regla,
      momento: momento,
      titulo: '${json['titulo'] ?? ''}',
      cuerpo: '${json['cuerpo'] ?? ''}',
      estado: estado,
    );
  }

  static TipoOrigenRecordatorio? _tipoDesde(Object? v) {
    for (final e in TipoOrigenRecordatorio.values) {
      if (e.name == v) return e;
    }
    return null;
  }

  static ReglaRecordatorio? _reglaDesde(Object? v) {
    for (final e in ReglaRecordatorio.values) {
      if (e.name == v) return e;
    }
    return null;
  }

  static EstadoRecordatorio? _estadoDesde(Object? v) {
    for (final e in EstadoRecordatorio.values) {
      if (e.name == v) return e;
    }
    return null;
  }
}
