import 'package:dio/dio.dart';

import '../../../core/cliente_dio.dart';
import '../../../core/constantes.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/resumen_inicio.dart';
import 'repositorio_inicio.dart';

class RepositorioInicioApi implements RepositorioInicio {
  const RepositorioInicioApi(this._cliente);

  final ClienteDio _cliente;

  @override
  Future<ResumenInicio> obtenerResumen() async {
    try {
      final respuesta = await _cliente.dio.get<Map<String, dynamic>>(
        Constantes.rutaInicio,
      );
      final datos = respuesta.data ?? const <String, dynamic>{};
      return ResumenInicio.fromJson(Map<String, dynamic>.from(datos));
    } on DioException catch (e) {
      final codigo = e.response?.statusCode;
      if (codigo == 401) {
        throw const ExcepcionAuth(
          'La sesión expiró, vuelve a iniciar sesión',
          codigo: 'no_autorizado',
        );
      }
      if (codigo == null) {
        throw const ExcepcionAuth(
          'No se pudo conectar con el servidor. Inténtalo de nuevo.',
          codigo: 'sin_conexion',
        );
      }
      final data = e.response?.data;
      if (data is Map && data['detail'] is String) {
        throw ExcepcionAuth(data['detail'] as String, codigo: 'http_$codigo');
      }
      throw ExcepcionAuth(
        'Error del servidor ($codigo). Inténtalo de nuevo.',
        codigo: 'http_$codigo',
      );
    }
  }
}
