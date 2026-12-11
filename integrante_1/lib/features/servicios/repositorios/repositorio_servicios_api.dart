import 'package:dio/dio.dart';

import '../../../core/cliente_dio.dart';
import '../../../core/constantes.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/servicio.dart';
import 'repositorio_servicios.dart';

class RepositorioServiciosApi implements RepositorioServicios {
  const RepositorioServiciosApi(this._cliente);
  final ClienteDio _cliente;

  @override
  Future<List<Servicio>> listar({String? categoria, bool todos = false}) async {
    try {
      final qp = <String, dynamic>{};
      if (categoria != null && categoria.isNotEmpty) qp['categoria'] = categoria;
      if (todos) qp['todos'] = '1';
      final r = await _cliente.dio.get<List<dynamic>>(Constantes.rutaServicios, queryParameters: qp.isEmpty ? null : qp);
      return (r.data ?? const <dynamic>[])
          .whereType<Map>()
          .map((e) => Servicio.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<Servicio> obtener(int id) async {
    try {
      final r = await _cliente.dio.get<Map<String, dynamic>>('${Constantes.rutaServicios}$id/');
      return Servicio.fromJson(_map(r.data));
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<Servicio> crear(Servicio servicio) async {
    try {
      final r = await _cliente.dio.post<Map<String, dynamic>>(Constantes.rutaServicios, data: servicio.toJson());
      return Servicio.fromJson(_map(r.data));
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<Servicio> actualizar(Servicio servicio) async {
    try {
      final r = await _cliente.dio.patch<Map<String, dynamic>>('${Constantes.rutaServicios}${servicio.id}/', data: servicio.toJson());
      return Servicio.fromJson(_map(r.data));
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  Map<String, dynamic> _map(Object? d) => d is Map<String, dynamic> ? d : d is Map ? Map<String, dynamic>.from(d) : const {};

  ExcepcionAuth _conv(DioException e) {
    final c = e.response?.statusCode;
    final d = e.response?.data;
    if (d is Map && d['detail'] is String) return ExcepcionAuth(d['detail'] as String, codigo: 'http_$c');
    if (c == 403) return const ExcepcionAuth('No tienes permisos para esta acción.', codigo: 'forbidden');
    if (c == null) return const ExcepcionAuth('No se pudo conectar con el servidor. Inténtalo de nuevo.', codigo: 'sin_conexion');
    return ExcepcionAuth('Error del servidor ($c). Inténtalo de nuevo.', codigo: 'http_$c');
  }
}
