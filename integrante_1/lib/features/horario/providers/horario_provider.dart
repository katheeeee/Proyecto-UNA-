import 'package:flutter/foundation.dart';

import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/bloque_horario.dart';
import '../repositorios/repositorio_horario.dart';

class HorarioProvider extends ChangeNotifier {
  HorarioProvider(this._repositorio);

  final RepositorioHorario _repositorio;

  bool _cargando = false;
  bool _guardando = false;
  String? _error;
  List<BloqueHorario> _bloques = const [];
  String _diaSeleccionado = _diaActual();
  final Set<int> _recordatorios = <int>{};

  bool get cargando => _cargando;
  bool get guardando => _guardando;
  String? get error => _error;
  List<BloqueHorario> get bloques => List.unmodifiable(_bloques);
  String get diaSeleccionado => _diaSeleccionado;
  Set<int> get recordatoriosActivos => Set.unmodifiable(_recordatorios);

  static const List<String> dias = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  List<BloqueHorario> get bloquesDelDia {
    final lista = _bloques.where((b) => b.dia == _diaSeleccionado).toList()
      ..sort((a, b) => a.horaInicio.compareTo(b.horaInicio));
    return lista;
  }

  static String _diaActual() {
    return dias[DateTime.now().weekday - 1];
  }

  void seleccionarDia(String dia) {
    if (_diaSeleccionado == dia) return;
    _diaSeleccionado = dia;
    notifyListeners();
  }

  Future<void> cargar() async {
    if (_cargando) return;
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      _bloques = await _repositorio.listar();
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      _bloques = const [];
    } catch (_) {
      _error = 'No se pudo cargar el horario. Inténtalo de nuevo.';
      _bloques = const [];
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<bool> guardar({
    int? id,
    required String curso,
    required String aula,
    required String docente,
    required String dia,
    required String horaInicio,
    required String horaFin,
  }) async {
    _guardando = true;
    _error = null;
    notifyListeners();
    try {
      final bloque = BloqueHorario(
        id: id ?? 0,
        curso: curso.trim(),
        aula: aula.trim(),
        docente: docente.trim(),
        dia: dia,
        horaInicio: horaInicio,
        horaFin: horaFin,
      );
      if (id == null) {
        await _repositorio.crear(bloque);
      } else {
        await _repositorio.actualizar(bloque);
      }
      _bloques = await _repositorio.listar();
      return true;
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      return false;
    } catch (_) {
      _error = 'No se pudo guardar la clase. Inténtalo de nuevo.';
      return false;
    } finally {
      _guardando = false;
      notifyListeners();
    }
  }

  Future<bool> eliminar(int id) async {
    _error = null;
    try {
      await _repositorio.eliminar(id);
      _bloques = _bloques.where((b) => b.id != id).toList();
      _recordatorios.remove(id);
      notifyListeners();
      return true;
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'No se pudo eliminar la clase. Inténtalo de nuevo.';
      notifyListeners();
      return false;
    }
  }

  bool recordatorioActivo(int id) => _recordatorios.contains(id);

  void marcarRecordatorio(int id, bool activo) {
    if (activo) {
      _recordatorios.add(id);
    } else {
      _recordatorios.remove(id);
    }
    notifyListeners();
  }

  void limpiarError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }
}
