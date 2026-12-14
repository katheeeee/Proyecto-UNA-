import '../modelos/usuario_admin.dart';

abstract class RepositorioAdminUsuarios {
  Future<List<UsuarioAdmin>> listar({String? rol, bool? activo, String? q});
  Future<UsuarioAdmin> actualizar(int id, {bool? activo, String? rol});
  Future<UsuarioAdmin> crear({
    required String nombre,
    required String correo,
    required String contrasena,
    required String rol,
  });
}
