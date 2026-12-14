import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';

import '../../../core/cliente_dio.dart';
import '../../../core/constantes.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/bloque_detectado.dart';
import '../modelos/bloque_horario.dart';
import 'repositorio_horario.dart';

class RepositorioHorarioApi implements RepositorioHorario {
  const RepositorioHorarioApi(this._cliente);

  final ClienteDio _cliente;

  @override
  Future<List<BloqueHorario>> listar({String? dia, bool hoy = false}) async {
    try {
      final query = <String, dynamic>{};
      if (hoy) query['hoy'] = '1';
      if (dia != null && dia.isNotEmpty) query['dia'] = dia;
      final respuesta = await _cliente.dio.get<List<dynamic>>(
        Constantes.rutaHorario,
        queryParameters: query.isEmpty ? null : query,
      );
      final datos = respuesta.data ?? const <dynamic>[];
      return datos
          .whereType<Map>()
          .map((e) => BloqueHorario.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<BloqueHorario> crear(BloqueHorario bloque) async {
    try {
      final respuesta = await _cliente.dio.post<Map<String, dynamic>>(
        Constantes.rutaHorario,
        data: bloque.toJsonCrear(),
      );
      return BloqueHorario.fromJson(_mapa(respuesta.data));
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<BloqueHorario> actualizar(BloqueHorario bloque) async {
    try {
      final respuesta = await _cliente.dio.patch<Map<String, dynamic>>(
        '${Constantes.rutaHorario}${bloque.id}/',
        data: bloque.toJsonCrear(),
      );
      return BloqueHorario.fromJson(_mapa(respuesta.data));
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<void> eliminar(int id) async {
    try {
      await _cliente.dio.delete<void>('${Constantes.rutaHorario}$id/');
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<ResultadoAnalisisHorario> analizarFoto({
    required List<int> bytes,
    required String nombreArchivo,
    String? tipoContenido,
  }) async {
    try {
      final form = FormData.fromMap({
        'imagen': MultipartFile.fromBytes(
          bytes,
          filename: nombreArchivo,
          contentType: _mediaType(tipoContenido, nombreArchivo),
        ),
      });
      final respuesta = await _cliente.dio.post<Map<String, dynamic>>(
        Constantes.rutaHorarioAnalizarFoto,
        data: form,
        options: Options(
          contentType: 'multipart/form-data',
          sendTimeout: const Duration(seconds: 120),
          receiveTimeout: const Duration(seconds: 120),
        ),
      );
      return ResultadoAnalisisHorario.fromJson(_mapa(respuesta.data));
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  @override
  Future<List<BloqueHorario>> guardarBloques(
    List<BloqueDetectado> bloques,
  ) async {
    try {
      final respuesta = await _cliente.dio.post<Map<String, dynamic>>(
        Constantes.rutaHorarioBloques,
        data: {'bloques': bloques.map((e) => e.toJson()).toList()},
      );
      final datos = _mapa(respuesta.data)['bloques'];
      if (datos is List) {
        return datos
            .whereType<Map>()
            .map((e) => BloqueHorario.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw _convertir(e);
    }
  }

  MediaType? _mediaType(String? tipoContenido, String nombre) {
    final tipo = (tipoContenido ?? '').toLowerCase().trim();
    if (tipo.contains('/')) {
      final partes = tipo.split('/');
      if (partes.length == 2 && partes[0].isNotEmpty && partes[1].isNotEmpty) {
        return MediaType(partes[0], partes[1]);
      }
    }
    final n = nombre.toLowerCase();
    if (n.endsWith('.png')) {
      return MediaType('image', 'png');
    }
    if (n.endsWith('.webp')) {
      return MediaType('image', 'webp');
    }
    if (n.endsWith('.jpg') || n.endsWith('.jpeg')) {
      return MediaType('image', 'jpeg');
    }
    return null;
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
      if (detalle is String && detalle.isNotEmpty) {
        mensaje = detalle;
      }
      if (mensaje == null) {
        for (final entry in datos.entries) {
          final valor = entry.value;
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
      return const ExcepcionAuth(
        'La sesión expiró, vuelve a iniciar sesión',
        codigo: 'no_autorizado',
      );
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const ExcepcionAuth(
        'La conexión tardó demasiado. Verifica tu internet e inténtalo de nuevo.',
        codigo: 'timeout',
      );
    }
    if (codigo == null) {
      return const ExcepcionAuth(
        'No se pudo conectar con el servidor. Inténtalo de nuevo.',
        codigo: 'sin_conexion',
      );
    }
    return ExcepcionAuth(
      'Error del servidor ($codigo). Inténtalo de nuevo.',
      codigo: 'http_$codigo',
    );
  }
}
