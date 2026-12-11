import 'package:dio/dio.dart';

import '../../../core/cliente_dio.dart';
import '../../../core/constantes.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/recordatorio.dart';
import 'repositorio_recordatorios.dart';

class RepositorioRecordatoriosApi implements RepositorioRecordatorios {
  const RepositorioRecordatoriosApi(this._cliente);

  final ClienteDio _cliente;

  @override
  Future<List<Recordatorio>> listar({bool pendientes = false}) async {
    try {
      final respuesta = await _cliente.dio.get<List<dynamic>>(
        Constantes.rutaRecordatorios,
        queryParameters: pendientes ? const {'pendientes': '1'} : null,
      );
      final datos = respuesta.data ?? const <dynamic>[];
      return datos
          .whereType<Map>()
          .map((e) => Recordatorio.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<Recordatorio> marcarLeido(int id) async {
    try {
      final respuesta = await _cliente.dio.post<Map<String, dynamic>>(
        '${Constantes.rutaRecordatorios}$id/leido/',
      );
      return Recordatorio.fromJson(_mapa(respuesta.data));
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<int> marcarTodosLeidos() async {
    try {
      final respuesta = await _cliente.dio.post<Map<String, dynamic>>(
        '${Constantes.rutaRecordatorios}leer-todos/',
      );
      final datos = _mapa(respuesta.data);
      return (datos['marcados'] as num?)?.toInt() ?? 0;
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<void> registrarDispositivo(String token, {String plataforma = 'android'}) async {
    try {
      await _cliente.dio.post<void>(
        Constantes.rutaDispositivos,
        data: {'token': token, 'plataforma': plataforma},
      );
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<void> eliminarDispositivo(String token) async {
    try {
      await _cliente.dio.delete<void>(
        Constantes.rutaDispositivos,
        data: {'token': token},
      );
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
    final codigo = error.response?.statusCode;
    final data = error.response?.data;
    if (data is Map && data['detail'] is String) {
      return ExcepcionAuth(data['detail'] as String, codigo: 'http_$codigo');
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
