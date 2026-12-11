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
      final data = r.data;
      if (data is Map<String, dynamic>) {
        return RespuestaServicioSocial.fromJson(data);
      }
      if (data is Map) {
        return RespuestaServicioSocial.fromJson(
          Map<String, dynamic>.from(data),
        );
      }
      throw const ExcepcionAuth(
        'Respuesta inválida del servidor.',
        codigo: 'respuesta_invalida',
      );
    } on DioException catch (e) {
      final c = e.response?.statusCode;
      if (c == null) {
        return Future.error(
          const ExcepcionAuth(
            'No se pudo conectar con el servidor. Inténtalo de nuevo.',
            codigo: 'sin_conexion',
          ),
        );
      }
      return Future.error(
        ExcepcionAuth(
          'Error del servidor ($c). Inténtalo de nuevo.',
          codigo: 'http_$c',
        ),
      );
    }
  }
}
