import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class HorarioService {
  // Android Emulator: 10.0.2.2
  // Windows: localhost

  static String get baseUrl {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://127.0.0.1:3000';
    }

    return 'http://localhost:3000';
  }

  Future<List<Map<String, dynamic>>> obtenerHorarios(int usuarioId) async {
    final url = Uri.parse('$baseUrl/api/horarios/$usuarioId');

    final http.Response respuesta;

    try {
      respuesta = await http.get(url).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw Exception(
          'El servidor tardó demasiado en responder. Intenta nuevamente.');
    } on http.ClientException {
      throw Exception(
          'No se pudo conectar con el servidor. Verifica tu conexión e intenta nuevamente.');
    }

    if (respuesta.statusCode == 200) {
      final datos = jsonDecode(respuesta.body);

      final List<dynamic> lista = datos['horarios'];

      return lista
          .map((elemento) => Map<String, dynamic>.from(elemento))
          .toList();
    }

    // 400, 404 o 500: se muestra el mensaje que envía la API
    throw Exception(_leerMensaje(respuesta));
  }

  String _leerMensaje(http.Response respuesta) {
    try {
      final datos = jsonDecode(respuesta.body);

      if (datos is Map && datos['mensaje'] != null) {
        return datos['mensaje'].toString();
      }
    } catch (_) {}

    return 'Error al consultar horarios: ${respuesta.statusCode}';
  }
}