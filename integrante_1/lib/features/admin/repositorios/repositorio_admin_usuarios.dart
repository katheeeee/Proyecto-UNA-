import '../modelos/usuario_admin.dart';

abstract class RepositorioAdminUsuarios {
  Future<List<UsuarioAdmin>> listar({String? rol, bool? activo, String? q});
  Future<UsuarioAdmin> actualizar(int id, {bool? activo, String? rol});
}
