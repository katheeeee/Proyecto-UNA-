import 'package:flutter_test/flutter_test.dart';
import 'package:integrante_1/features/auth/datos/mock_db.dart';
import 'package:integrante_1/features/auth/modelos/actividad.dart';
import 'package:integrante_1/features/auth/modelos/usuario.dart';
import 'package:integrante_1/features/auth/repositorios/excepcion_auth.dart';
import 'package:integrante_1/features/auth/repositorios/repositorio_auth_mock.dart';

void main() {
  late RepositorioAuthMock repositorio;

  setUp(() {
    repositorio = RepositorioAuthMock(db: MockDb(), retraso: Duration.zero);
  });

  test('inicia sesión con el usuario de prueba', () async {
    final sesion = await repositorio.iniciarSesion(
      correo: 'ana@est.unap.edu.pe',
      contrasena: 'UnapDemo2026',
    );

    expect(sesion.token, isNotEmpty);
    expect(sesion.usuario.correo, 'ana@est.unap.edu.pe');
    expect(sesion.usuario.nombreCompleto, 'Ana Quispe Mamani');
  });

  test('rechaza credenciales incorrectas', () async {
    await expectLater(
      repositorio.iniciarSesion(
        correo: 'ana@est.unap.edu.pe',
        contrasena: 'incorrecta',
      ),
      throwsA(isA<ExcepcionAuth>()),
    );
  });

  test('rechaza correo duplicado en el registro', () async {
    await expectLater(
      repositorio.registrar(
        nombreCompleto: 'Otra Persona',
        correo: 'ana@est.unap.edu.pe',
        escuelaProfesional: 'Ingeniería Civil',
        contrasena: '87654321',
      ),
      throwsA(isA<ExcepcionAuth>()),
    );
  });

  test('permite registrarse y luego iniciar sesión', () async {
    await repositorio.registrar(
      nombreCompleto: 'Luis Condori',
      correo: 'luis@est.unap.edu.pe',
      escuelaProfesional: 'Ingeniería Civil',
      contrasena: '87654321',
    );

    final sesion = await repositorio.iniciarSesion(
      correo: 'luis@est.unap.edu.pe',
      contrasena: '87654321',
    );

    expect(sesion.usuario.nombreCompleto, 'Luis Condori');
    expect(sesion.usuario.escuelaProfesional, 'Ingeniería Civil');
  });

  test('actualiza el perfil del usuario autenticado', () async {
    await repositorio.iniciarSesion(
      correo: 'ana@est.unap.edu.pe',
      contrasena: 'UnapDemo2026',
    );

    final actualizado = await repositorio.actualizarPerfil(
      nombreCompleto: 'Ana Quispe Mamani',
      escuelaProfesional: 'Ingeniería de Software',
    );

    expect(actualizado.escuelaProfesional, 'Ingeniería de Software');
    final perfil = await repositorio.obtenerPerfil();
    expect(perfil.escuelaProfesional, 'Ingeniería de Software');
  });

  test('cambia la contraseña y permite entrar con la nueva', () async {
    await repositorio.iniciarSesion(
      correo: 'ana@est.unap.edu.pe',
      contrasena: 'UnapDemo2026',
    );

    final token = await repositorio.cambiarContrasena(
      actual: 'UnapDemo2026',
      nueva: 'NuevaClave2026',
    );

    expect(token, isNotEmpty);
    await expectLater(
      repositorio.iniciarSesion(
        correo: 'ana@est.unap.edu.pe',
        contrasena: 'UnapDemo2026',
      ),
      throwsA(isA<ExcepcionAuth>()),
    );
    final sesion = await repositorio.iniciarSesion(
      correo: 'ana@est.unap.edu.pe',
      contrasena: 'NuevaClave2026',
    );
    expect(sesion.usuario.correo, 'ana@est.unap.edu.pe');
  });

  test('rechaza el cambio con la contraseña actual incorrecta', () async {
    await repositorio.iniciarSesion(
      correo: 'ana@est.unap.edu.pe',
      contrasena: 'UnapDemo2026',
    );

    await expectLater(
      repositorio.cambiarContrasena(
        actual: 'incorrecta',
        nueva: 'NuevaClave2026',
      ),
      throwsA(isA<ExcepcionAuth>()),
    );
  });

  test('devuelve 6 actividades pendientes ordenadas por fecha', () async {
    await repositorio.iniciarSesion(
      correo: 'ana@est.unap.edu.pe',
      contrasena: 'UnapDemo2026',
    );

    final actividades = await repositorio.obtenerActividadesPendientes();

    expect(actividades, hasLength(6));
    expect(
      actividades.every((actividad) => actividad.esPendiente),
      isTrue,
    );
    for (var i = 1; i < actividades.length; i++) {
      expect(
        actividades[i].fechaEntrega.isBefore(actividades[i - 1].fechaEntrega),
        isFalse,
      );
    }
  });

  test('restaura la sesión con un token válido', () async {
    final sesion = await repositorio.iniciarSesion(
      correo: 'ana@est.unap.edu.pe',
      contrasena: 'UnapDemo2026',
    );

    final otroRepositorio = RepositorioAuthMock(
      db: MockDb(),
      retraso: Duration.zero,
    );
    final usuario = await otroRepositorio.restaurarSesion(sesion.token);

    expect(usuario.correo, 'ana@est.unap.edu.pe');
  });

  test('rechaza un token inválido', () async {
    await expectLater(
      repositorio.restaurarSesion('token-invalido'),
      throwsA(isA<ExcepcionAuth>()),
    );
  });

  test('serializa y deserializa modelos', () {
    final usuario = Usuario.fromJson({
      'id': 7,
      'nombre': 'Ana Quispe',
      'correo': 'ana@est.unap.edu.pe',
      'escuela_profesional': 'Ingeniería de Sistemas',
      'codigo': '20200001',
      'rol': 'estudiante',
    });
    expect(usuario.id, '7');
    expect(usuario.nombreCompleto, 'Ana Quispe');
    expect(usuario.toJson()['nombre'], 'Ana Quispe');

    final actividad = Actividad.fromJson({
      'id': 'a1',
      'titulo': 'Tarea',
      'curso': 'Curso',
      'tipo': 'actividad',
      'fecha_entrega': '2026-11-10T14:30:00.000',
      'completada': false,
      'descripcion': 'x',
    });

    expect(actividad.tipo, TipoActividad.actividad);
    expect(actividad.fechaEntrega.hour, 14);
    expect(actividad.toJson()['completada'], false);
  });
}
