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
  Future<RespuestaInterprovincial> obtenerInterprovincial() async {
    try {
      final r = await _cliente.dio.get<dynamic>(
        Constantes.rutaTransporteInterprovincial,
      );
      final data = r.data;
      if (data is Map<String, dynamic>) {
        return RespuestaInterprovincial.fromJson(data);
      }
      if (data is Map) {
        return RespuestaInterprovincial.fromJson(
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
        throw const ExcepcionAuth(
          'No se pudo conectar con el servidor. Inténtalo de nuevo.',
          codigo: 'sin_conexion',
        );
      }
      throw ExcepcionAuth(
        'Error del servidor ($c). Inténtalo de nuevo.',
        codigo: 'http_$c',
      );
    }
  }
}
