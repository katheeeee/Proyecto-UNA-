import 'package:dio/dio.dart';

import '../../../core/cliente_dio.dart';
import '../../../core/constantes.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/comedor.dart';
import 'repositorio_comedor.dart';

class RepositorioComedorApi implements RepositorioComedor {
  const RepositorioComedorApi(this._cliente);
  final ClienteDio _cliente;

  @override
  Future<({Map<String, String> horarios, List<MenuComida> menus})>
  obtenerMenu() async {
    try {
      final r = await _cliente.dio.get<Map<String, dynamic>>(
        Constantes.rutaComedorMenu,
      );
      final datos = _map(r.data);
      final horariosRaw = datos['horarios'];
      final horarios = <String, String>{};
      if (horariosRaw is Map) {
        for (final e in horariosRaw.entries) {
          final v = e.value;
          if (v is Map) {
            horarios['${e.key}'] = '${v['inicio'] ?? ''}-${v['fin'] ?? ''}';
          }
        }
      }
      final menus = (datos['menus'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => MenuComida.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return (horarios: horarios, menus: menus);
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<List<ObjetoExtraviado>> listarExtraviados({
    bool resueltos = false,
    String? tipo,
  }) async {
    try {
      final qp = <String, dynamic>{};
      if (resueltos) qp['resueltos'] = '1';
      if (tipo != null && tipo.isNotEmpty) qp['tipo'] = tipo;
      final r = await _cliente.dio.get<List<dynamic>>(
        Constantes.rutaComedorExtraviados,
        queryParameters: qp.isEmpty ? null : qp,
      );
      return (r.data ?? const <dynamic>[])
          .whereType<Map>()
          .map((e) => ObjetoExtraviado.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<ObjetoExtraviado> reportar({
    required String tipo,
    required String titulo,
    required String descripcion,
    required String lugar,
  }) async {
    try {
      final r = await _cliente.dio.post<Map<String, dynamic>>(
        Constantes.rutaComedorExtraviados,
        data: {
          'tipo': tipo,
          'titulo': titulo,
          'descripcion': descripcion,
          'lugar': lugar,
        },
      );
      return ObjetoExtraviado.fromJson(_map(r.data));
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<ObjetoExtraviado> marcarResuelto(int id) async {
    try {
      final r = await _cliente.dio.patch<Map<String, dynamic>>(
        '${Constantes.rutaComedorExtraviados}$id/',
        data: {'resuelto': true},
      );
      return ObjetoExtraviado.fromJson(_map(r.data));
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<void> guardarMenu({
    required String dia,
    required String comida,
    required List<String> platos,
  }) async {
    try {
      await _cliente.dio.post<Map<String, dynamic>>(
        Constantes.rutaComedorMenu,
        data: {'dia': dia, 'comida': comida, 'platos': platos},
      );
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  Map<String, dynamic> _map(Object? d) => d is Map<String, dynamic>
      ? d
      : d is Map
      ? Map<String, dynamic>.from(d)
      : const {};

  ExcepcionAuth _conv(DioException e) {
    final c = e.response?.statusCode;
    final d = e.response?.data;
    if (d is Map) {
      final msg = d['detail'] ?? d['error'];
      if (msg is String && msg.isNotEmpty) {
        return ExcepcionAuth(msg, codigo: 'http_$c');
      }
    }
    if (c == 401) {
      return const ExcepcionAuth(
        'Tu sesión expiró. Inicia sesión nuevamente.',
        codigo: 'sesion_expirada',
      );
    }
    if (c == 403) {
      return const ExcepcionAuth(
        'No tienes permisos para esta acción.',
        codigo: 'forbidden',
      );
    }
    if (c == null) {
      return const ExcepcionAuth(
        'No se pudo conectar con el servidor. Inténtalo de nuevo.',
        codigo: 'sin_conexion',
      );
    }
    return ExcepcionAuth(
      'Error del servidor ($c). Inténtalo de nuevo.',
      codigo: 'http_$c',
    );
  }
}
