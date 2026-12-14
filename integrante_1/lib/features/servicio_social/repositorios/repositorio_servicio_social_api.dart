import 'package:dio/dio.dart';

import '../../../core/cliente_dio.dart';
import '../../../core/constantes.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/servicio_social.dart';
import 'repositorio_servicio_social.dart';

class RepositorioServicioSocialApi implements RepositorioServicioSocial {
  const RepositorioServicioSocialApi(this._cliente);
  final ClienteDio _cliente;

  @override
  Future<RespuestaServicioSocial> obtener() async {
    try {
      final r = await _cliente.dio.get<dynamic>(Constantes.rutaServicioSocial);
      return RespuestaServicioSocial.fromJson(_map(r.data));
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<ServicioSocialInfo> actualizarServicio({
    String? nombre,
    String? descripcion,
    String? ubicacion,
    String? correo,
    String? telefono,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (nombre != null) data['nombre'] = nombre;
      if (descripcion != null) data['descripcion'] = descripcion;
      if (ubicacion != null) data['ubicacion'] = ubicacion;
      if (correo != null) data['correo'] = correo;
      if (telefono != null) data['telefono'] = telefono;
      final r = await _cliente.dio.patch<Map<String, dynamic>>(
        Constantes.rutaSocialServicio,
        data: data,
      );
      return ServicioSocialInfo.fromJson(_map(r.data));
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<HorarioAtencionSocialModel> crearHorario({
    required int diaSemana,
    required String horaInicio,
    required String horaFin,
  }) async {
    try {
      final r = await _cliente.dio.post<Map<String, dynamic>>(
        Constantes.rutaSocialHorarios,
        data: {
          'dia_semana': diaSemana,
          'hora_inicio': horaInicio,
          'hora_fin': horaFin,
        },
      );
      return HorarioAtencionSocialModel.fromJson(_map(r.data));
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  @override
  Future<void> eliminarHorario(int id) async {
    try {
      await _cliente.dio.delete<dynamic>(
        '${Constantes.rutaSocialHorarios}$id/',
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
        'No tienes permisos para gestionar el servicio social.',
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
