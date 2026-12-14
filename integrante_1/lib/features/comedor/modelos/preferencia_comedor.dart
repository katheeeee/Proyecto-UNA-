class PreferenciaComedor {
  const PreferenciaComedor({required this.turno});

  final String turno;

  bool get ninguno => turno == 'ninguno';

  Map<String, dynamic> toJson() => {'turno': turno};

  factory PreferenciaComedor.fromJson(Map<String, dynamic> json) {
    final turno = '${json['turno'] ?? 'ninguno'}';
    const validos = {'desayuno', 'almuerzo', 'cena', 'ninguno'};
    return PreferenciaComedor(turno: validos.contains(turno) ? turno : 'ninguno');
  }

  static const ninguna = PreferenciaComedor(turno: 'ninguno');
}
