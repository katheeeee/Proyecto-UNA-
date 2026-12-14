import 'package:dio/dio.dart';

import '../../../core/cliente_dio.dart';
import '../../../core/constantes.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/usuario_admin.dart';
import 'repositorio_admin_usuarios.dart';

class RepositorioAdminUsuariosApi implements RepositorioAdminUsuarios {
  const RepositorioAdminUsuariosApi(this._cliente);
  final ClienteDio _cliente;

  @override
  Future<List<UsuarioAdmin>> listar({String? rol, bool? activo, String? q}) async {
    try {
      final qp = <String, dynamic>{};
      if (rol != null && rol.isNotEmpty) qp['rol'] = rol;
      if (activo != null) qp['activo'] = activo ? 'true' : 'false';
      if (q != null && q.isNotEmpty) qp['q'] = q;
      final r = await _cliente.dio.get<List<dynamic>>(Constantes.rutaAdminUsuarios, queryParameters: qp.isEmpty ? null : qp);
      return (r.data ?? const <dynamic>[])
          .whereType<Map>()
          .map((e) => UsuarioAdmin.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) { throw _conv(e); }
  }

  @override
  Future<UsuarioAdmin> actualizar(int id, {bool? activo, String? rol}) async {
    try {
      final data = <String, dynamic>{};
      if (activo != null) data['activo'] = activo;
      if (rol != null) data['rol'] = rol;
      final r = await _cliente.dio.patch<Map<String, dynamic>>('${Constantes.rutaAdminUsuarios}$id/', data: data);
      return UsuarioAdmin.fromJson(_map(r.data));
    } on DioException catch (e) { throw _conv(e); }
  }

  @override
  Future<UsuarioAdmin> crear({
    required String nombre,
    required String correo,
    required String contrasena,
    required String rol,
  }) async {
    try {
      final r = await _cliente.dio.post<Map<String, dynamic>>(
        Constantes.rutaAdminUsuarios,
        data: {
          'nombre': nombre,
          'correo': correo,
          'contrasena': contrasena,
          'rol': rol,
        },
      );
      return UsuarioAdmin.fromJson(_map(r.data));
    } on DioException catch (e) { throw _conv(e); }
  }

  Map<String, dynamic> _map(Object? d) => d is Map<String, dynamic> ? d : d is Map ? Map<String, dynamic>.from(d) : const {};

  ExcepcionAuth _conv(DioException e) {
    final c = e.response?.statusCode;
    final d = e.response?.data;
    if (d is Map) {
      final detalle = d['detail'];
      if (detalle is String && detalle.isNotEmpty) {
        return ExcepcionAuth(detalle, codigo: 'http_$c');
      }
      for (final valor in d.values) {
        if (valor is List && valor.isNotEmpty && valor.first is String) {
          return ExcepcionAuth(valor.first as String, codigo: 'http_$c');
        }
        if (valor is String && valor.isNotEmpty) {
          return ExcepcionAuth(valor, codigo: 'http_$c');
        }
      }
    }
    if (c == 403) return const ExcepcionAuth('No tienes permisos de administrador.', codigo: 'forbidden');
    if (c == null) return const ExcepcionAuth('No se pudo conectar con el servidor. Inténtalo de nuevo.', codigo: 'sin_conexion');
    return ExcepcionAuth('Error del servidor ($c). Inténtalo de nuevo.', codigo: 'http_$c');
  }
}
