import 'package:dio/dio.dart';

import '../../../core/cliente_dio.dart';
import '../../../core/constantes.dart';
import '../../auth/modelos/actividad.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import 'repositorio_actividades.dart';

class RepositorioActividadesApi implements RepositorioActividades {
  const RepositorioActividadesApi(this._cliente);

  final ClienteDio _cliente;

  @override
  Future<List<Actividad>> listar({bool pendientes = false}) async {
    try {
      final respuesta = await _cliente.dio.get<List<dynamic>>(
        Constantes.rutaActividades,
        queryParameters: pendientes ? const {'pendientes': '1'} : null,
      );
      final datos = respuesta.data ?? const <dynamic>[];
      return datos
          .whereType<Map>()
          .map((e) => Actividad.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<Actividad> crear(Actividad actividad) async {
    try {
      final respuesta = await _cliente.dio.post<Map<String, dynamic>>(
        Constantes.rutaActividades,
        data: actividad.toJsonCrear(),
      );
      final mapa = _mapa(respuesta.data);
      final act = mapa['actividad'];
      if (act is Map) return Actividad.fromJson(Map<String, dynamic>.from(act));
      return Actividad.fromJson(mapa);
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<Actividad> actualizar(Actividad actividad) async {
    try {
      final respuesta = await _cliente.dio.patch<Map<String, dynamic>>(
        '${Constantes.rutaActividades}${actividad.id}/',
        data: actividad.toJsonCrear()..['completada'] = actividad.completada,
      );
      return Actividad.fromJson(_mapa(respuesta.data));
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<void> eliminar(int id) async {
    try {
      await _cliente.dio.delete<void>('${Constantes.rutaActividades}$id/');
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  Map<String, dynamic> _mapa(Object? datos) {
    if (datos is Map<String, dynamic>) return datos;
    if (datos is Map) return Map<String, dynamic>.from(datos);
    return const <String, dynamic>{};
  }

  ExcepcionAuth _convertir(DioException error) {
    final datos = error.response?.data;
    String? mensaje;
    if (datos is Map) {
      final detalle = datos['detail'];
      if (detalle is String && detalle.isNotEmpty) mensaje = detalle;
      if (mensaje == null) {
        for (final valor in datos.values) {
          if (valor is List && valor.isNotEmpty && valor.first is String) {
            mensaje = valor.first as String;
            break;
          }
          if (valor is String) {
            mensaje = valor;
            break;
          }
        }
      }
    }
    final codigo = error.response?.statusCode;
    if (mensaje != null && mensaje.isNotEmpty) {
      return ExcepcionAuth(mensaje, codigo: 'http_$codigo');
    }
    if (codigo == 401) {
      return const ExcepcionAuth('La sesión expiró, vuelve a iniciar sesión.', codigo: 'no_autorizado');
    }
    if (codigo == null) {
      return const ExcepcionAuth('No se pudo conectar con el servidor. Inténtalo de nuevo.', codigo: 'sin_conexion');
    }
    return ExcepcionAuth('Error del servidor ($codigo). Inténtalo de nuevo.', codigo: 'http_$codigo');
  }
}
