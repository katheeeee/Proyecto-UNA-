import 'package:dio/dio.dart';

import 'almacen_sesion.dart';
import 'constantes.dart';

class ClienteDio {
  ClienteDio(this._almacen, {this.onTokenExpirado}) {
    _dio = Dio(
      BaseOptions(
        baseUrl: Constantes.apiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: const {'Accept': 'application/json'},
      ),
    );
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (opciones, manejador) async {
          final ruta = opciones.path;
          final esLogin = ruta.contains(Constantes.rutaLogin);
          final esRegistro = ruta.contains(Constantes.rutaRegistro);
          if (!esLogin && !esRegistro) {
            final token = await _almacen.leerToken();
            if (token != null && token.isNotEmpty) {
              opciones.headers['Authorization'] = 'Bearer $token';
            }
          }
          manejador.next(opciones);
        },
        onError: (error, manejador) async {
          final ruta = error.requestOptions.path;
          final esLogin = ruta.contains(Constantes.rutaLogin);
          final esRegistro = ruta.contains(Constantes.rutaRegistro);
          if (error.response?.statusCode == 401 && !esLogin && !esRegistro) {
            await _almacen.eliminarToken();
            final callback = onTokenExpirado;
            if (callback != null) {
              await callback();
            }
          }
          manejador.next(error);
        },
      ),
    );
  }

  final AlmacenSesion _almacen;
  Future<void> Function()? onTokenExpirado;

  late final Dio _dio;

  Dio get dio => _dio;
}
