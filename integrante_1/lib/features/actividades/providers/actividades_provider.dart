import 'package:flutter/foundation.dart';

import '../../auth/modelos/actividad.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../../../core/notificaciones/modelos_recordatorio.dart';
import '../../../core/notificaciones/programador_recordatorios.dart';
import '../repositorios/repositorio_actividades.dart';

class ActividadesProvider extends ChangeNotifier {
  ActividadesProvider(this._repositorio, {this.recordatorios});

  final RepositorioActividades _repositorio;
  final ProgramadorRecordatorios? recordatorios;

  bool _cargando = false;
  bool _guardando = false;
  String? _error;
  List<Actividad> _actividades = const [];
  bool _soloPendientes = true;

  bool get cargando => _cargando;
  bool get guardando => _guardando;
  String? get error => _error;
  List<Actividad> get actividades => List.unmodifiable(_actividades);
  bool get soloPendientes => _soloPendientes;

  void cambiarFiltro(bool pendientes) {
    if (_soloPendientes == pendientes) return;
    _soloPendientes = pendientes;
    notifyListeners();
    cargar();
  }

  Future<void> cargar() async {
    if (_cargando) return;
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      _actividades = await _repositorio.listar(pendientes: _soloPendientes);
      await _sincronizarRecordatorios();
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      _actividades = const [];
    } catch (_) {
      _error = 'No se pudieron cargar las actividades. Inténtalo de nuevo.';
      _actividades = const [];
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<void> sincronizarRecordatorios() async {
    await _sincronizarRecordatorios();
  }

  Future<void> _sincronizarRecordatorios() async {
    final servicio = recordatorios;
    if (servicio == null) return;
    try {
      final todas = await _repositorio.listar(pendientes: false);
      await servicio.sincronizarActividades(todas.map(_fuente).toList());
    } catch (_) {}
  }

  ActividadRecordatorioFuente _fuente(Actividad a) {
    return ActividadRecordatorioFuente(
      id: a.id,
      titulo: a.titulo,
      curso: a.curso,
      tipo: a.tipo.valorApi,
      fechaEntrega: a.fechaEntrega,
      completada: a.completada,
    );
  }

  Future<bool> guardar({
    String? id,
    required String titulo,
    required String curso,
    required TipoActividad tipo,
    required DateTime fechaEntrega,
    required String descripcion,
    bool completada = false,
  }) async {
    _guardando = true;
    _error = null;
    notifyListeners();
    try {
      final actividad = Actividad(
        id: id ?? '0',
        titulo: titulo.trim(),
        curso: curso.trim(),
        tipo: tipo,
        fechaEntrega: fechaEntrega,
        descripcion: descripcion.trim(),
        completada: completada,
      );
      final Actividad guardada = id == null
          ? await _repositorio.crear(actividad)
          : await _repositorio.actualizar(actividad);
      await cargar();
      final servicio = recordatorios;
      if (servicio != null) {
        await servicio.sincronizarActividades([
          ..._actividades.map(_fuente).where((e) => e.id != guardada.id),
          _fuente(guardada),
        ]);
      }
      return true;
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      return false;
    } catch (_) {
      _error = 'No se pudo guardar la actividad. Inténtalo de nuevo.';
      return false;
    } finally {
      _guardando = false;
      notifyListeners();
    }
  }

  Future<bool> cambiarCompletada(Actividad actividad, bool completada) async {
    try {
      final actualizada = Actividad(
        id: actividad.id,
        titulo: actividad.titulo,
        curso: actividad.curso,
        tipo: actividad.tipo,
        fechaEntrega: actividad.fechaEntrega,
        descripcion: actividad.descripcion,
        completada: completada,
      );
      final guardada = await _repositorio.actualizar(actualizada);
      await cargar();
      final servicio = recordatorios;
      if (servicio != null) {
        await servicio.sincronizarActividades([
          ..._actividades.map(_fuente).where((e) => e.id != guardada.id),
          _fuente(guardada),
        ]);
      }
      return true;
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'No se pudo actualizar la actividad.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> eliminar(int id) async {
    try {
      await _repositorio.eliminar(id);
      await recordatorios?.cancelarPorOrigen(TipoOrigenRecordatorio.actividad, '$id');
      _actividades = _actividades.where((a) => a.id != '$id').toList();
      notifyListeners();
      return true;
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'No se pudo eliminar la actividad.';
      notifyListeners();
      return false;
    }
  }

  void limpiarError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }
}
