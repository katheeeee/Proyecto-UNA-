import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../modelos/recordatorio_medico.dart';

class RecordatorioMedicoStore {
  static const String _clave = 'recordatorios_servicios_salud_v1';

  Future<List<RecordatorioMedico>> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final crudo = prefs.getString(_clave);
    if (crudo == null || crudo.isEmpty) return [];
    final decoded = jsonDecode(crudo);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map>()
        .map((e) => RecordatorioMedico.fromJson(Map<String, dynamic>.from(e)))
        .where((e) => e.id.isNotEmpty)
        .toList();
  }

  Future<void> guardar(List<RecordatorioMedico> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clave, jsonEncode(items.map((e) => e.toJson()).toList()));
  }
}
