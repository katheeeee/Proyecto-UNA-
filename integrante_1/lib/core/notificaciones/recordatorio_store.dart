import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'modelos_recordatorio.dart';

class RecordatorioStore {
  static const String _clave = 'recordatorios_locales_v1';
  static const String _claveVencidas = 'recordatorios_vencidas_v1';

  Future<Map<String, RecordatorioLocal>> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final crudo = prefs.getString(_clave);
    if (crudo == null || crudo.isEmpty) return {};
    final decoded = jsonDecode(crudo);
    if (decoded is! List) return {};
    final mapa = <String, RecordatorioLocal>{};
    for (final item in decoded) {
      if (item is! Map) continue;
      final r = RecordatorioLocal.fromJson(Map<String, dynamic>.from(item));
      if (r != null) mapa[r.clave] = r;
    }
    return mapa;
  }

  Future<void> guardar(Map<String, RecordatorioLocal> items) async {
    final prefs = await SharedPreferences.getInstance();
    final lista = items.values.map((e) => e.toJson()).toList();
    await prefs.setString(_clave, jsonEncode(lista));
  }

  Future<Set<String>> cargarVencidasNotificadas() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = prefs.getStringList(_claveVencidas) ?? const [];
    return lista.toSet();
  }

  Future<void> guardarVencidasNotificadas(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_claveVencidas, ids.toList());
  }
}
