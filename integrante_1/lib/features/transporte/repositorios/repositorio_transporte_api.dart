import 'package:dio/dio.dart';

import '../../../core/cliente_dio.dart';
import '../../../core/constantes.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/destino_interprovincial.dart';
import 'repositorio_transporte.dart';

class RepositorioTransporteApi implements RepositorioTransporte {
  const RepositorioTransporteApi(this._cliente);
  final ClienteDio _cliente;

  @override
  Future<RespuestaInterprovincial> obtenerInterprovincial({
    bool todos = false,
  }) async {
    try {
      final r = await _cliente.dio.get<dynamic>(
        Constantes.rutaTransporteInterprovincial,
        queryParameters: todos ? {'todos': 1} : null,
      );
      return RespuestaInterprovincial.fromJson(_map(r.data));
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<DestinoInterprovincial> crearDestino({
    required String provincia,
    String puntoSalida = '',
    String horarios = '',
    String descripcion = '',
    int orden = 0,
    bool activo = true,
  }) async {
    try {
      final r = await _cliente.dio.post<Map<String, dynamic>>(
        Constantes.rutaTransporteInterprovincial,
        data: {
          'provincia': provincia,
          'punto_salida': puntoSalida,
          'horarios': horarios,
          'descripcion': descripcion,
          'orden': orden,
          'activo': activo,
        },
      );
      return DestinoInterprovincial.fromJson(_map(r.data));
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<DestinoInterprovincial> actualizarDestino(
    int id, {
    String? provincia,
    String? puntoSalida,
    String? horarios,
    String? descripcion,
    int? orden,
    bool? activo,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (provincia != null) data['provincia'] = provincia;
      if (puntoSalida != null) data['punto_salida'] = puntoSalida;
      if (horarios != null) data['horarios'] = horarios;
      if (descripcion != null) data['descripcion'] = descripcion;
      if (orden != null) data['orden'] = orden;
      if (activo != null) data['activo'] = activo;
      final r = await _cliente.dio.patch<Map<String, dynamic>>(
        '${Constantes.rutaTransporteInterprovincial}$id/',
        data: data,
      );
      return DestinoInterprovincial.fromJson(_map(r.data));
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<void> eliminarDestino(int id) async {
    try {
      await _cliente.dio.delete<dynamic>(
        '${Constantes.rutaTransporteInterprovincial}$id/',
      );
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  Map<String, dynamic> _map(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ExcepcionAuth(
      'Respuesta inválida del servidor.',
      codigo: 'respuesta_invalida',
    );
  }

  ExcepcionAuth _conv(DioException e) {
    final c = e.response?.statusCode;
    final d = e.response?.data;
    if (d is Map) {
      final detalle = d['detail'] ?? d['error'];
      if (detalle is String && detalle.isNotEmpty) {
        return ExcepcionAuth(detalle, codigo: 'http_$c');
      }
      for (final valor in d.values) {
        if (valor is List && valor.isNotEmpty && valor.first is String) {
          return ExcepcionAuth(valor.first as String, codigo: 'http_$c');
        }
      }
    }
    if (c == 403) {
      return const ExcepcionAuth(
        'No tienes permisos para gestionar transporte.',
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
