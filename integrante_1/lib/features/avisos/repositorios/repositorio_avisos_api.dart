import 'package:dio/dio.dart';

import '../../../core/cliente_dio.dart';
import '../../../core/constantes.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/aviso.dart';
import 'repositorio_avisos.dart';

class RepositorioAvisosApi implements RepositorioAvisos {
  const RepositorioAvisosApi(this._cliente);
  final ClienteDio _cliente;

  @override
  Future<List<Aviso>> listar({String? servicio}) async {
    try {
      final qp = (servicio != null && servicio.isNotEmpty) ? {'servicio': servicio} : null;
      final r = await _cliente.dio.get<List<dynamic>>(Constantes.rutaAvisos, queryParameters: qp);
      return (r.data ?? const <dynamic>[])
          .whereType<Map>()
          .map((e) => Aviso.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) { throw _conv(e); }
  }

  @override
  Future<Aviso> crear({required String titulo, required String mensaje, required String servicio}) async {
    try {
      final r = await _cliente.dio.post<Map<String, dynamic>>(Constantes.rutaAvisos, data: {'titulo': titulo, 'mensaje': mensaje, 'servicio': servicio});
      final m = _map(r.data);
      final a = m['aviso'];
      return Aviso.fromJson(a is Map ? Map<String, dynamic>.from(a) : m);
    } on DioException catch (e) { throw _conv(e); }
  }

  @override
  Future<Aviso> actualizar(int id, {String? titulo, String? mensaje, String? servicio}) async {
    try {
      final data = <String, dynamic>{};
      if (titulo != null) data['titulo'] = titulo;
      if (mensaje != null) data['mensaje'] = mensaje;
      if (servicio != null) data['servicio'] = servicio;
      final r = await _cliente.dio.patch<Map<String, dynamic>>('${Constantes.rutaAvisos}$id/', data: data);
      return Aviso.fromJson(_map(r.data));
    } on DioException catch (e) { throw _conv(e); }
  }

  @override
  Future<void> eliminar(int id) async {
    try { await _cliente.dio.delete<void>('${Constantes.rutaAvisos}$id/'); }
    on DioException catch (e) { throw _conv(e); }
  }

  Map<String, dynamic> _map(Object? d) => d is Map<String, dynamic> ? d : d is Map ? Map<String, dynamic>.from(d) : const {};

  ExcepcionAuth _conv(DioException e) {
    final c = e.response?.statusCode;
    final d = e.response?.data;
    if (d is Map) {
      final msg = d['detail'] ?? d['error'];
      if (msg is String && msg.isNotEmpty) return ExcepcionAuth(msg, codigo: 'http_$c');
    }
    if (c == 403) return const ExcepcionAuth('No tienes permisos para esta acción.', codigo: 'forbidden');
    if (c == null) return const ExcepcionAuth('No se pudo conectar con el servidor. Inténtalo de nuevo.', codigo: 'sin_conexion');
    return ExcepcionAuth('Error del servidor ($c). Inténtalo de nuevo.', codigo: 'http_$c');
  }
}
