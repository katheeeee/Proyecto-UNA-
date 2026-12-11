import 'package:flutter/foundation.dart';

import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/servicio.dart';
import '../repositorios/repositorio_servicios.dart';

class ServiciosProvider extends ChangeNotifier {
  ServiciosProvider(this._repo);
  final RepositorioServicios _repo;

  bool _cargando = false;
  bool _guardando = false;
  String? _error;
  List<Servicio> _items = const [];
  String _categoria = '';
  bool _todos = false;

  bool get cargando => _cargando;
  bool get guardando => _guardando;
  String? get error => _error;
  List<Servicio> get items => List.unmodifiable(_items);
  String get categoria => _categoria;
  bool get todos => _todos;

  void setCategoria(String v) { _categoria = v; notifyListeners(); cargar(); }
  void setTodos(bool v) { _todos = v; notifyListeners(); cargar(); }

  Future<void> cargar() async {
    if (_cargando) return;
    _cargando = true; _error = null; notifyListeners();
    try {
      _items = await _repo.listar(categoria: _categoria.isEmpty ? null : _categoria, todos: _todos);
    } on ExcepcionAuth catch (e) { _error = e.mensaje; _items = const []; }
    catch (_) { _error = 'No se pudieron cargar los servicios.'; _items = const []; }
    finally { _cargando = false; notifyListeners(); }
  }

  Future<bool> guardar({int? id, required String nombre, required String descripcion, required String categoria, required bool activo}) async {
    _guardando = true; _error = null; notifyListeners();
    try {
      final s = Servicio(id: id ?? 0, nombre: nombre.trim(), descripcion: descripcion.trim(), categoria: categoria, activo: activo);
      if (id == null) { await _repo.crear(s); } else { await _repo.actualizar(s); }
      await cargar();
      return true;
    } on ExcepcionAuth catch (e) { _error = e.mensaje; return false; }
    catch (_) { _error = 'No se pudo guardar el servicio.'; return false; }
    finally { _guardando = false; notifyListeners(); }
  }
}
