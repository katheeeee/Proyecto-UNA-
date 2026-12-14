import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class RecordatorioEventoStore {
  static const String _clave = 'recordatorios_eventos_v1';

  Future<Map<int, DateTime>> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final crudo = prefs.getString(_clave);
    if (crudo == null || crudo.isEmpty) return {};
    final decoded = jsonDecode(crudo);
    if (decoded is! Map) return {};
    final mapa = <int, DateTime>{};
    decoded.forEach((clave, valor) {
      final id = int.tryParse('$clave');
      final fecha = DateTime.tryParse('$valor');
      if (id != null && fecha != null) {
        mapa[id] = fecha.toLocal();
      }
    });
    return mapa;
  }

  Future<void> guardar(Map<int, DateTime> eventos) async {
    final prefs = await SharedPreferences.getInstance();
    final mapa = <String, String>{
      for (final entrada in eventos.entries)
        '${entrada.key}': entrada.value.toUtc().toIso8601String(),
    };
    await prefs.setString(_clave, jsonEncode(mapa));
  }
}
