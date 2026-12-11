import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/notificaciones/notificaciones_service.dart';
import '../modelos/bloque_horario.dart';

class RecordatoriosClaseService {
  RecordatoriosClaseService(this._notificaciones);

  static const String _clave = 'recordatorios_clase';
  static const int _offsetId = 1000;

  final NotificacionesService _notificaciones;

  int _idNotificacion(int idClase) => _offsetId + idClase;

  Future<Set<int>> activos() async {
    final preferencias = await SharedPreferences.getInstance();
    final lista = preferencias.getStringList(_clave) ?? const [];
    return lista.map(int.tryParse).whereType<int>().toSet();
  }

  Future<void> _guardar(Set<int> ids) async {
    final preferencias = await SharedPreferences.getInstance();
    await preferencias.setStringList(_clave, ids.map((id) => '$id').toList());
  }

  Future<bool> activar(BloqueHorario bloque) async {
    if (!await _notificaciones.solicitarPermiso()) return false;
    await _programar(bloque);
    final ids = await activos();
    ids.add(bloque.id);
    await _guardar(ids);
    return true;
  }

  Future<void> desactivar(int idClase) async {
    await _notificaciones.desactivarRecordatorio(_idNotificacion(idClase));
    final ids = await activos();
    ids.remove(idClase);
    await _guardar(ids);
  }

  Future<Set<int>> sincronizar(List<BloqueHorario> bloques) async {
    final ids = await activos();
    final porId = {for (final bloque in bloques) bloque.id: bloque};
    var cambiado = false;
    for (final id in ids.toList()) {
      final bloque = porId[id];
      if (bloque == null) {
        await _notificaciones.desactivarRecordatorio(_idNotificacion(id));
        ids.remove(id);
        cambiado = true;
      } else {
        await _programar(bloque);
      }
    }
    if (cambiado) await _guardar(ids);
    return ids;
  }

  Future<void> _programar(BloqueHorario bloque) {
    return _notificaciones.activarRecordatorio(
      id: _idNotificacion(bloque.id),
      curso: bloque.curso,
      aula: bloque.aula,
      dia: bloque.dia,
      horaInicio: bloque.horaInicio,
    );
  }
}
