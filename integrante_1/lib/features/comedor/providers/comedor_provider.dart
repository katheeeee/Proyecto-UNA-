import 'package:flutter/foundation.dart';

import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/comedor.dart';
import '../repositorios/repositorio_comedor.dart';

class ComedorProvider extends ChangeNotifier {
  ComedorProvider(this._repo);
  final RepositorioComedor _repo;

  bool _cargandoMenu = false;
  bool _cargandoObjetos = false;
  bool _guardando = false;
  String? _errorMenu;
  String? _errorObjetos;
  List<MenuComida> _menus = const [];
  Map<String, String> _horarios = const {};
  List<ObjetoExtraviado> _objetos = const [];
  String _filtroTipo = '';

  bool get cargandoMenu => _cargandoMenu;
  bool get cargandoObjetos => _cargandoObjetos;
  bool get guardando => _guardando;
  String? get errorMenu => _errorMenu;
  String? get errorObjetos => _errorObjetos;
  List<MenuComida> get menus => List.unmodifiable(_menus);
  Map<String, String> get horarios => Map.unmodifiable(_horarios);
  List<ObjetoExtraviado> get objetos => List.unmodifiable(_objetos);
  String get filtroTipo => _filtroTipo;

  List<ObjetoExtraviado> get objetosFiltrados {
    if (_filtroTipo.isEmpty) return objetos;
    return _objetos.where((o) => o.tipo == _filtroTipo).toList();
  }

  void setFiltroTipo(String tipo) {
    if (_filtroTipo == tipo) return;
    _filtroTipo = tipo;
    notifyListeners();
  }

  Future<void> cargarMenu() async {
    if (_cargandoMenu) return;
    _cargandoMenu = true;
    _errorMenu = null;
    notifyListeners();
    try {
      final r = await _repo.obtenerMenu();
      _menus = r.menus;
      _horarios = r.horarios;
    } on ExcepcionAuth catch (e) {
      _errorMenu = e.mensaje;
      _menus = const [];
      _horarios = const {};
    } catch (_) {
      _errorMenu = 'No se pudo cargar el menú.';
      _menus = const [];
      _horarios = const {};
    } finally {
      _cargandoMenu = false;
      notifyListeners();
    }
  }

  Future<void> cargarObjetos() async {
    if (_cargandoObjetos) return;
    _cargandoObjetos = true;
    _errorObjetos = null;
    notifyListeners();
    try {
      _objetos = await _repo.listarExtraviados();
    } on ExcepcionAuth catch (e) {
      _errorObjetos = e.mensaje;
      _objetos = const [];
    } catch (_) {
      _errorObjetos = 'No se pudieron cargar los objetos extraviados.';
      _objetos = const [];
    } finally {
      _cargandoObjetos = false;
      notifyListeners();
    }
  }

  Future<bool> reportar({
    required String tipo,
    required String titulo,
    required String descripcion,
    required String lugar,
  }) async {
    _guardando = true;
    _errorObjetos = null;
    notifyListeners();
    try {
      await _repo.reportar(
        tipo: tipo,
        titulo: titulo.trim(),
        descripcion: descripcion.trim(),
        lugar: lugar.trim(),
      );
      await cargarObjetos();
      return true;
    } on ExcepcionAuth catch (e) {
      _errorObjetos = e.mensaje;
      return false;
    } catch (_) {
      _errorObjetos = 'No se pudo publicar el reporte.';
      return false;
    } finally {
      _guardando = false;
      notifyListeners();
    }
  }

  Future<bool> marcarResuelto(int id) async {
    try {
      await _repo.marcarResuelto(id);
      _objetos = _objetos.where((o) => o.id != id).toList();
      notifyListeners();
      return true;
    } on ExcepcionAuth catch (e) {
      _errorObjetos = e.mensaje;
      notifyListeners();
      return false;
    } catch (_) {
      _errorObjetos = 'No se pudo actualizar el reporte.';
      notifyListeners();
      return false;
    }
  }
}
