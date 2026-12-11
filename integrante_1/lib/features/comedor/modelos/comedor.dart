class MenuComida {
  const MenuComida({
    required this.dia,
    required this.comida,
    required this.platos,
  });

  final String dia;
  final String comida;
  final List<String> platos;

  factory MenuComida.fromJson(Map<String, dynamic> json) {
    return MenuComida(
      dia: (json['dia'] ?? '') as String,
      comida: (json['comida'] ?? '') as String,
      platos: (json['platos'] as List<dynamic>? ?? const [])
          .map((e) => '$e')
          .toList(),
    );
  }
}

class ObjetoExtraviado {
  const ObjetoExtraviado({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.descripcion,
    required this.lugar,
    required this.resuelto,
    required this.fechaReporte,
    required this.reportadoPor,
    required this.esMio,
  });

  final int id;
  final String tipo;
  final String titulo;
  final String descripcion;
  final String lugar;
  final bool resuelto;
  final DateTime? fechaReporte;
  final String reportadoPor;
  final bool esMio;

  factory ObjetoExtraviado.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final fecha = json['fecha_reporte'];
    return ObjetoExtraviado(
      id: id is int ? id : int.tryParse('$id') ?? 0,
      tipo: (json['tipo'] ?? '') as String,
      titulo: (json['titulo'] ?? '') as String,
      descripcion: (json['descripcion'] ?? '') as String,
      lugar: (json['lugar'] ?? '') as String,
      resuelto: json['resuelto'] == true,
      fechaReporte: fecha is String
          ? DateTime.tryParse(fecha)?.toLocal()
          : null,
      reportadoPor: (json['reportado_por'] ?? '') as String,
      esMio: json['es_mio'] == true,
    );
  }
}
