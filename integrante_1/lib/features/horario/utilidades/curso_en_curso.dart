import '../modelos/bloque_horario.dart';

BloqueHorario? cursoEnCurso(
  List<BloqueHorario> bloques,
  DateTime momento,
) {
  final dia = _nombreDia(momento.weekday);
  final minutos = momento.hour * 60 + momento.minute;
  BloqueHorario? encontrado;
  var mejorInicio = -1;
  for (final bloque in bloques) {
    if (_normalizar(bloque.dia) != _normalizar(dia)) continue;
    final inicio = _minutos(bloque.horaInicio);
    final fin = _minutos(bloque.horaFin);
    if (inicio == null || fin == null) continue;
    if (minutos >= inicio && minutos < fin && inicio > mejorInicio) {
      encontrado = bloque;
      mejorInicio = inicio;
    }
  }
  return encontrado;
}

String? cursoSugeridoAhora(List<BloqueHorario> bloques, {DateTime? ahora}) {
  final curso = cursoEnCurso(bloques, ahora ?? DateTime.now())?.curso.trim();
  return curso == null || curso.isEmpty ? null : curso;
}

String _nombreDia(int dia) {
  const nombres = {
    DateTime.monday: 'Lunes',
    DateTime.tuesday: 'Martes',
    DateTime.wednesday: 'Miércoles',
    DateTime.thursday: 'Jueves',
    DateTime.friday: 'Viernes',
    DateTime.saturday: 'Sábado',
    DateTime.sunday: 'Domingo',
  };
  return nombres[dia] ?? '';
}

int? _minutos(String hora) {
  final partes = hora.split(':');
  if (partes.length < 2) return null;
  final h = int.tryParse(partes[0]);
  final m = int.tryParse(partes[1]);
  if (h == null || m == null) return null;
  return h * 60 + m;
}

String _normalizar(String valor) {
  return valor
      .trim()
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u');
}
