class Servicio {
  const Servicio({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.categoria,
    required this.activo,
  });

  final int id;
  final String nombre;
  final String descripcion;
  final String categoria;
  final bool activo;

  factory Servicio.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    return Servicio(
      id: id is int ? id : int.tryParse('$id') ?? 0,
      nombre: (json['nombre'] ?? '') as String,
      descripcion: (json['descripcion'] ?? '') as String,
      categoria: (json['categoria'] ?? '') as String,
      activo: _bool(json['estado'] ?? json['activo'] ?? true),
    );
  }

  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        'descripcion': descripcion,
        'categoria': categoria,
        'estado': activo,
      };

  static bool _bool(Object? v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    final s = '$v'.toLowerCase();
    return s == 'true' || s == '1';
  }
}
