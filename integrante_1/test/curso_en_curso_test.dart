import 'package:flutter_test/flutter_test.dart';
import 'package:integrante_1/features/horario/modelos/bloque_horario.dart';
import 'package:integrante_1/features/horario/utilidades/curso_en_curso.dart';

BloqueHorario bloque({
  required String curso,
  required String dia,
  required String inicio,
  required String fin,
}) {
  return BloqueHorario(
    id: curso.hashCode,
    curso: curso,
    aula: 'A-101',
    docente: 'Docente',
    dia: dia,
    horaInicio: inicio,
    horaFin: fin,
  );
}

void main() {
  final bloques = [
    bloque(curso: 'Matemática', dia: 'Lunes', inicio: '08:00', fin: '10:00'),
    bloque(curso: 'Física', dia: 'Lunes', inicio: '09:00', fin: '11:00'),
    bloque(curso: 'Química', dia: 'Miércoles', inicio: '10:00', fin: '12:00'),
  ];

  test('detecta el curso en curso y elige el de inicio más reciente', () {
    final momento = DateTime(2026, 12, 14, 9, 30);
    expect(cursoEnCurso(bloques, momento)?.curso, 'Física');
  });

  test('detecta un curso en un día con tilde', () {
    final momento = DateTime(2026, 12, 16, 10, 45);
    expect(cursoEnCurso(bloques, momento)?.curso, 'Química');
  });

  test('la hora de fin ya no cuenta como clase en curso', () {
    final momento = DateTime(2026, 12, 14, 10, 0);
    expect(cursoEnCurso(bloques, momento)?.curso, 'Física');
    final despues = DateTime(2026, 12, 14, 11, 0);
    expect(cursoEnCurso(bloques, despues), isNull);
  });

  test('no sugiere curso en otro día u horario', () {
    expect(cursoEnCurso(bloques, DateTime(2026, 12, 15, 9)), isNull);
    expect(cursoEnCurso(bloques, DateTime(2026, 12, 14, 7)), isNull);
  });

  test('sin bloques no hay sugerencia', () {
    expect(cursoSugeridoAhora(const [], ahora: DateTime.now()), isNull);
  });
}
