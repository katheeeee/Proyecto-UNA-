import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/notificaciones/modelos_recordatorio.dart';
import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/notificaciones/programador_recordatorios.dart';
import '../modelos/bloque_horario.dart';

class RecordatoriosClaseService {
  RecordatoriosClaseService(this._notificaciones);

  static const String _clave = 'recordatorios_clase';
  static const int _offsetId = 1000;

  final NotificacionesService _notificaciones;
  ProgramadorRecordatorios? _programador;
  Set<int>? _cacheActivos;

  void configurarProgramador(ProgramadorRecordatorios programador) {
    _programador = programador;
  }

  int _idNotificacion(int idClase) => _offsetId + idClase;

  Future<Set<int>> activos() async {
    if (_cacheActivos != null) return Set.unmodifiable(_cacheActivos!);
    final prefs = await SharedPreferences.getInstance();
    final lista = prefs.getStringList(_clave) ?? const [];
    _cacheActivos = lista.map(int.tryParse).whereType<int>().toSet();
    return Set.unmodifiable(_cacheActivos!);
  }

  Future<void> _guardar(Set<int> ids) async {
    _cacheActivos = {...ids};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_clave, ids.map((e) => '$e').toList());
  }

  Future<bool> activar(BloqueHorario bloque) async {
    final permiso = await _notificaciones.solicitarPermiso();
    if (!permiso) return false;
    await _programar(bloque);
    final ids = (await activos()).toSet()..add(bloque.id);
    await _guardar(ids);
    return true;
  }

  Future<void> desactivar(int idClase) async {
    final p = _programador;
    if (p != null) {
      await p.cancelarPorOrigen(TipoOrigenRecordatorio.clase, '$idClase');
    } else {
      await _notificaciones.desactivarRecordatorio(_idNotificacion(idClase));
    }
    final ids = (await activos()).toSet()..remove(idClase);
    await _guardar(ids);
  }

  Future<Set<int>> sincronizar(List<BloqueHorario> bloques) async {
    final ids = (await activos()).toSet();
    final porId = {for (final b in bloques) b.id: b};
    var cambiado = false;
    for (final id in ids.toList()) {
      final bloque = porId[id];
      if (bloque == null) {
        if (_programador != null) {
          await _programador!.cancelarPorOrigen(TipoOrigenRecordatorio.clase, '$id');
        } else {
          await _notificaciones.desactivarRecordatorio(_idNotificacion(id));
        }
        ids.remove(id);
        cambiado = true;
      } else {
        await _programar(bloque);
      }
    }
    if (cambiado) await _guardar(ids);
    return Set.unmodifiable(ids);
  }

  Future<void> _programar(BloqueHorario bloque) async {
    final p = _programador;
    if (p != null) {
      await p.sincronizarClases([_fuente(bloque)]);
      return;
    }
    await _notificaciones.activarRecordatorio(
      id: _idNotificacion(bloque.id),
      curso: bloque.curso,
      aula: bloque.aula,
      dia: bloque.dia,
      horaInicio: bloque.horaInicio,
    );
  }

  ClaseRecordatorioFuente _fuente(BloqueHorario b) {
    return ClaseRecordatorioFuente(
      id: b.id,
      curso: b.curso,
      aula: b.aula,
      dia: b.dia,
      horaInicio: b.horaInicio,
    );
  }
}
