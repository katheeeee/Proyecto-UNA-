import 'package:flutter/foundation.dart';

import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/bloque_detectado.dart';
import '../modelos/bloque_horario.dart';
import '../repositorios/repositorio_horario.dart';
import '../servicios/recordatorios_clase_service.dart';

class HorarioProvider extends ChangeNotifier {
  HorarioProvider(this._repositorio, {RecordatoriosClaseService? recordatorios})
    : _recordatoriosClase = recordatorios;

  final RepositorioHorario _repositorio;
  final RecordatoriosClaseService? _recordatoriosClase;

  bool _cargando = false;
  bool _guardando = false;
  bool _analizando = false;
  String? _error;
  String? _errorAnalisis;
  List<BloqueHorario> _bloques = const [];
  List<BloqueDetectado> _bloquesDetectados = [];
  List<String> _advertenciasAnalisis = const [];
  String _diaSeleccionado = _diaActual();
  final Set<int> _recordatorios = <int>{};

  bool get cargando => _cargando;
  bool get guardando => _guardando;
  bool get analizando => _analizando;
  String? get error => _error;
  String? get errorAnalisis => _errorAnalisis;
  List<BloqueHorario> get bloques => List.unmodifiable(_bloques);
  List<BloqueDetectado> get bloquesDetectados =>
      List.unmodifiable(_bloquesDetectados);
  List<String> get advertenciasAnalisis =>
      List.unmodifiable(_advertenciasAnalisis);
  String get diaSeleccionado => _diaSeleccionado;
  Set<int> get recordatoriosActivos => Set.unmodifiable(_recordatorios);
  bool get tieneHorario => _bloques.isNotEmpty;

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
      await _sincronizarRecordatorios();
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

  Future<void> _sincronizarRecordatorios() async {
    final servicio = _recordatoriosClase;
    if (servicio == null) return;
    try {
      final activos = await servicio.sincronizar(_bloques);
      _recordatorios
        ..clear()
        ..addAll(activos);
    } catch (_) {
      _recordatorios.clear();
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
      await _sincronizarRecordatorios();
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
      try {
        await desactivarRecordatorio(id);
      } catch (_) {
        _recordatorios.remove(id);
      }
      _bloques = _bloques.where((b) => b.id != id).toList();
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

  Future<bool> activarRecordatorio(BloqueHorario bloque) async {
    final servicio = _recordatoriosClase;
    if (servicio == null) return false;
    final activado = await servicio.activar(bloque);
    if (activado) {
      _recordatorios.add(bloque.id);
      notifyListeners();
    }
    return activado;
  }

  Future<void> desactivarRecordatorio(int id) async {
    final servicio = _recordatoriosClase;
    if (servicio != null) {
      await servicio.desactivar(id);
    }
    if (_recordatorios.remove(id)) notifyListeners();
  }

  Future<bool> analizarFoto({
    required List<int> bytes,
    required String nombreArchivo,
    String? tipoContenido,
  }) async {
    _analizando = true;
    _errorAnalisis = null;
    notifyListeners();
    try {
      final resultado = await _repositorio.analizarFoto(
        bytes: bytes,
        nombreArchivo: nombreArchivo,
        tipoContenido: tipoContenido,
      );
      _bloquesDetectados = resultado.bloques;
      _advertenciasAnalisis = resultado.advertencias;
      if (_bloquesDetectados.isEmpty) {
        _errorAnalisis = 'No se detectaron clases en la imagen. Prueba con otra foto o regístralo manualmente.';
        return false;
      }
      return true;
    } on ExcepcionAuth catch (e) {
      _errorAnalisis = e.mensaje;
      return false;
    } catch (_) {
      _errorAnalisis = 'No se pudo analizar la foto. Inténtalo de nuevo.';
      return false;
    } finally {
      _analizando = false;
      notifyListeners();
    }
  }

  void limpiarAnalisis() {
    _bloquesDetectados = [];
    _advertenciasAnalisis = const [];
    _errorAnalisis = null;
    notifyListeners();
  }

  void actualizarBloqueDetectado(int index, BloqueDetectado bloque) {
    if (index < 0 || index >= _bloquesDetectados.length) return;
    _bloquesDetectados[index] = bloque;
    notifyListeners();
  }

  void eliminarBloqueDetectado(int index) {
    if (index < 0 || index >= _bloquesDetectados.length) return;
    _bloquesDetectados.removeAt(index);
    notifyListeners();
  }

  void agregarBloqueDetectado(BloqueDetectado bloque) {
    _bloquesDetectados.add(bloque);
    notifyListeners();
  }

  Future<bool> guardarDetectados() async {
    _guardando = true;
    _error = null;
    notifyListeners();
    try {
      _bloques = await _repositorio.guardarBloques(_bloquesDetectados);
      _bloquesDetectados = [];
      _advertenciasAnalisis = const [];
      await _sincronizarRecordatorios();
      return true;
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      return false;
    } catch (_) {
      _error = 'No se pudo guardar el horario. Inténtalo de nuevo.';
      return false;
    } finally {
      _guardando = false;
      notifyListeners();
    }
  }

  void limpiarError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  void limpiarErrorAnalisis() {
    if (_errorAnalisis == null) return;
    _errorAnalisis = null;
    notifyListeners();
  }
}
