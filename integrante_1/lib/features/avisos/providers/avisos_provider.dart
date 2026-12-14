import 'package:flutter/foundation.dart';

import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/aviso.dart';
import '../modelos/imagen_aviso.dart';
import '../repositorios/repositorio_avisos.dart';

class AvisosProvider extends ChangeNotifier {
  AvisosProvider(this._repo);
  final RepositorioAvisos _repo;

  bool _cargando = false;
  bool _guardando = false;
  String? _error;
  List<Aviso> _items = const [];
  String _servicio = '';

  bool get cargando => _cargando;
  bool get guardando => _guardando;
  String? get error => _error;
  List<Aviso> get items => List.unmodifiable(_items);
  String get servicio => _servicio;

  Future<void> setServicio(String v) async {
    _servicio = v;
    notifyListeners();
    await cargar();
  }

  Future<void> cargar() async {
    if (_cargando) return;
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _repo.listar(servicio: _servicio.isEmpty ? null : _servicio);
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      _items = const [];
    } catch (_) {
      _error = 'No se pudieron cargar los avisos.';
      _items = const [];
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<bool> guardar({
    int? id,
    required String titulo,
    required String mensaje,
    required String servicio,
    DateTime? fechaEvento,
    bool actualizarFechaEvento = false,
    ImagenAviso? imagen,
    bool quitarImagen = false,
  }) async {
    _guardando = true;
    _error = null;
    notifyListeners();
    try {
      if (id == null) {
        await _repo.crear(
          titulo: titulo.trim(),
          mensaje: mensaje.trim(),
          servicio: servicio,
          fechaEvento: fechaEvento,
          imagen: imagen,
        );
      } else {
        await _repo.actualizar(
          id,
          titulo: titulo.trim(),
          mensaje: mensaje.trim(),
          servicio: servicio,
          fechaEvento: fechaEvento,
          actualizarFechaEvento: actualizarFechaEvento,
          imagen: imagen,
          quitarImagen: quitarImagen,
        );
      }
      await cargar();
      return true;
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      return false;
    } catch (_) {
      _error = 'No se pudo guardar el aviso.';
      return false;
    } finally {
      _guardando = false;
      notifyListeners();
    }
  }

  Future<bool> eliminar(int id) async {
    try {
      await _repo.eliminar(id);
      _items = _items.where((a) => a.id != id).toList();
      notifyListeners();
      return true;
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'No se pudo eliminar el aviso.';
      notifyListeners();
      return false;
    }
  }
}
