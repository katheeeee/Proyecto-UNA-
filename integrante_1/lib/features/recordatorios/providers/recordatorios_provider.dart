import 'package:flutter/foundation.dart';

import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/recordatorio.dart';
import '../repositorios/repositorio_recordatorios.dart';

class RecordatoriosProvider extends ChangeNotifier {
  RecordatoriosProvider(this._repositorio);

  final RepositorioRecordatorios _repositorio;

  bool _cargando = false;
  String? _error;
  List<Recordatorio> _recordatorios = const [];
  bool _soloPendientes = true;

  bool get cargando => _cargando;
  String? get error => _error;
  List<Recordatorio> get recordatorios => List.unmodifiable(_recordatorios);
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
      _recordatorios = await _repositorio.listar(pendientes: _soloPendientes);
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      _recordatorios = const [];
    } catch (_) {
      _error = 'No se pudieron cargar los recordatorios. Inténtalo de nuevo.';
      _recordatorios = const [];
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<void> marcarLeido(int id) async {
    try {
      await _repositorio.marcarLeido(id);
      _recordatorios = _recordatorios.map((r) {
        if (r.id != id) return r;
        return Recordatorio(
          id: r.id,
          actividadId: r.actividadId,
          actividadTitulo: r.actividadTitulo,
          mensaje: r.mensaje,
          fechaHora: r.fechaHora,
          leido: true,
          enviado: r.enviado,
        );
      }).toList();
      if (_soloPendientes) {
        _recordatorios = _recordatorios.where((r) => !r.leido).toList();
      }
      notifyListeners();
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      notifyListeners();
    } catch (_) {
      _error = 'No se pudo marcar el recordatorio.';
      notifyListeners();
    }
  }

  Future<void> marcarTodosLeidos() async {
    try {
      await _repositorio.marcarTodosLeidos();
      await cargar();
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      notifyListeners();
    } catch (_) {
      _error = 'No se pudieron marcar los recordatorios.';
      notifyListeners();
    }
  }

  void limpiarError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }
}
