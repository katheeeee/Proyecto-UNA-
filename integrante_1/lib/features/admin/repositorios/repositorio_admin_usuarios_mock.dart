import '../../auth/datos/mock_db.dart';
import '../modelos/usuario_admin.dart';
import 'repositorio_admin_usuarios.dart';

class RepositorioAdminUsuariosMock implements RepositorioAdminUsuarios {
  RepositorioAdminUsuariosMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;

  @override
  Future<List<UsuarioAdmin>> listar({String? rol, bool? activo, String? q}) async {
    var items = _db.usuariosAdmin.toList();
    if (rol != null && rol.isNotEmpty) items = items.where((u)=>u.rol==rol).toList();
    if (activo != null) items = items.where((u)=>u.activo==activo).toList();
    if (q != null && q.isNotEmpty) {
      final t = q.toLowerCase();
      items = items.where((u)=>u.nombre.toLowerCase().contains(t) || u.correo.toLowerCase().contains(t)).toList();
    }
    return items;
  }

  @override
  Future<UsuarioAdmin> actualizar(int id, {bool? activo, String? rol}) async {
    final i = _db.usuariosAdmin.indexWhere((u)=>u.id==id);
    final cur = _db.usuariosAdmin[i];
    final n = UsuarioAdmin(id: cur.id, correo: cur.correo, nombre: cur.nombre, rol: rol ?? cur.rol, activo: activo ?? cur.activo, escuelaProfesional: cur.escuelaProfesional, codigo: cur.codigo, fechaRegistro: cur.fechaRegistro);
    _db.usuariosAdmin[i]=n; return n;
  }

  @override
  Future<UsuarioAdmin> crear({
    required String nombre,
    required String correo,
    required String contrasena,
    required String rol,
  }) async {
    var siguiente = 1;
    for (final u in _db.usuariosAdmin) {
      if (u.id >= siguiente) siguiente = u.id + 1;
    }
    final nuevo = UsuarioAdmin(
      id: siguiente,
      correo: correo,
      nombre: nombre,
      rol: rol,
      activo: true,
      escuelaProfesional: '',
      codigo: '',
      fechaRegistro: DateTime.now(),
    );
    _db.usuariosAdmin.add(nuevo);
    return nuevo;
  }
}
