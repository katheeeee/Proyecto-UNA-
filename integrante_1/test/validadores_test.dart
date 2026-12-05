import 'package:flutter_test/flutter_test.dart';
import 'package:integrante_1/core/validadores.dart';

void main() {
  test('registro acepta correo institucional sin importar mayúsculas', () {
    expect(
      Validadores.correoInstitucional('  alumno@EST.UNAP.EDU.PE '),
      isNull,
    );
  });

  test('registro rechaza correo de otro dominio', () {
    expect(
      Validadores.correoInstitucional('alumno@gmail.com'),
      'Usa tu correo institucional (@est.unap.edu.pe)',
    );
  });

  test('login conserva la validación general de correo', () {
    expect(Validadores.correo('estudiante@una.edu.pe'), isNull);
  });
}
