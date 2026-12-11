import 'package:dio/dio.dart';

import '../../../core/cliente_dio.dart';
import '../../../core/constantes.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/medico.dart';
import 'repositorio_medico.dart';

class RepositorioMedicoApi implements RepositorioMedico {
  const RepositorioMedicoApi(this._cliente);
  final ClienteDio _cliente;

  @override
  Future<RespuestaMedico> obtenerServicioMedico() async {
    try {
      final r = await _cliente.dio.get<dynamic>(Constantes.rutaMedico);
      final data = r.data;
      if (data is Map<String, dynamic>) return RespuestaMedico.fromJson(data);
      if (data is Map) {
        return RespuestaMedico.fromJson(Map<String, dynamic>.from(data));
      }
      throw const ExcepcionAuth(
        'Respuesta inválida del servidor.',
        codigo: 'respuesta_invalida',
      );
    } on DioException catch (e) {
      throw _conv(e);
    }
  }

  ExcepcionAuth _conv(DioException e) {
    final c = e.response?.statusCode;
    final d = e.response?.data;
    if (d is Map) {
      final msg = d['detail'] ?? d['error'];
      if (msg is String && msg.isNotEmpty) {
        return ExcepcionAuth(msg, codigo: 'http_$c');
      }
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
