import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../modelos/preferencia_comedor.dart';

class RecordatorioComedorStore {
  static const String _clave = 'preferencia_comedor_v1';

  Future<PreferenciaComedor> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final crudo = prefs.getString(_clave);
    if (crudo == null || crudo.isEmpty) return PreferenciaComedor.ninguna;
    final decoded = jsonDecode(crudo);
    if (decoded is! Map) return PreferenciaComedor.ninguna;
    return PreferenciaComedor.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<void> guardar(PreferenciaComedor pref) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clave, jsonEncode(pref.toJson()));
  }
}
