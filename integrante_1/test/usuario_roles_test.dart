import 'package:flutter_test/flutter_test.dart';
import 'package:integrante_1/features/admin/modelos/usuario_admin.dart';
import 'package:integrante_1/features/auth/modelos/usuario.dart';

Usuario usuario({
  String rol = 'estudiante',
  List<String> modulos = const [],
}) {
  return Usuario(
    id: '1',
    nombreCompleto: 'Ana Quispe',
    correo: 'ana@est.unap.edu.pe',
    escuelaProfesional: 'Ingeniería de Sistemas',
    rol: rol,
    modulos: modulos,
  );
}

void main() {
  test('un encargado solo gestiona su módulo', () {
    final encargado = usuario(rol: 'avisos', modulos: ['avisos']);

    expect(encargado.esGestor, isTrue);
    expect(encargado.esSuperadmin, isFalse);
    expect(encargado.puedeGestionar('avisos'), isTrue);
    expect(encargado.puedeGestionar('comedor'), isFalse);
    expect(encargado.puedeGestionar('usuarios'), isFalse);
  });

  test('el superadministrador gestiona todos los módulos', () {
    final admin = usuario(rol: 'superadmin');

    expect(admin.esSuperadmin, isTrue);
    expect(admin.puedeGestionar('avisos'), isTrue);
    expect(admin.puedeGestionar('comedor'), isTrue);
    expect(admin.puedeGestionar('usuarios'), isTrue);
  });

  test('el rol administrador antiguo sigue funcionando como superadmin', () {
    final admin = usuario(rol: 'administrador');

    expect(admin.esSuperadmin, isTrue);
    expect(admin.puedeGestionar('servicios'), isTrue);
  });

  test('un estudiante no gestiona ningún módulo', () {
    final estudiante = usuario();

    expect(estudiante.esGestor, isFalse);
    expect(estudiante.puedeGestionar('avisos'), isFalse);
  });

  test('interpreta el rol y los módulos del servidor', () {
    final u = Usuario.fromJson({
      'id': 7,
      'nombre': 'Encargado de Comedor',
      'correo': 'comedor@est.unap.edu.pe',
      'escuela_profesional': '',
      'codigo': '',
      'rol': 'comedor',
      'modulos': ['comedor'],
    });

    expect(u.rol, 'comedor');
    expect(u.modulos, ['comedor']);
    expect(u.puedeGestionar('comedor'), isTrue);
    expect(u.puedeGestionar('avisos'), isFalse);
    expect(u.toJson()['modulos'], ['comedor']);
  });

  test('el panel muestra la etiqueta del área asignada', () {
    const u = UsuarioAdmin(
      id: 1,
      correo: 'avisos@est.unap.edu.pe',
      nombre: 'Encargado de Avisos',
      rol: 'avisos',
      activo: true,
      escuelaProfesional: '',
      codigo: '',
    );

    expect(u.rolEtiqueta, 'Encargado de avisos');
    expect(u.esGestor, isTrue);
    expect(u.esSuperadmin, isFalse);
  });
}
