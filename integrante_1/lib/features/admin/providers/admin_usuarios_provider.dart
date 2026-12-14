import 'package:flutter/foundation.dart';

import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/usuario_admin.dart';
import '../repositorios/repositorio_admin_usuarios.dart';

class AdminUsuariosProvider extends ChangeNotifier {
  AdminUsuariosProvider(this._repo);
  final RepositorioAdminUsuarios _repo;

  bool _cargando=false; bool _guardando=false; String? _error;
  List<UsuarioAdmin> _items = const []; String _rol=''; String _activo=''; String _q='';

  bool get cargando=>_cargando; bool get guardando=>_guardando; String? get error=>_error;
  List<UsuarioAdmin> get items=>List.unmodifiable(_items);
  String get rol=>_rol; String get activo=>_activo; String get q=>_q;

  void setRol(String v){ _rol=v; notifyListeners(); cargar(); }
  void setActivo(String v){ _activo=v; notifyListeners(); cargar(); }
  void setQ(String v){ _q=v; notifyListeners(); cargar(); }

  Future<void> cargar() async {
    if(_cargando) return; _cargando=true; _error=null; notifyListeners();
    try {
      final activo = _activo=='' ? null : _activo=='true';
      _items = await _repo.listar(rol: _rol.isEmpty?null:_rol, activo: activo, q: _q.isEmpty?null:_q);
    } on ExcepcionAuth catch(e){ _error=e.mensaje; _items=const []; }
    catch(_){ _error='No se pudieron cargar los usuarios.'; _items=const []; }
    finally { _cargando=false; notifyListeners(); }
  }

  Future<bool> actualizar(int id,{bool? activo, String? rol}) async {
    _guardando=true; _error=null; notifyListeners();
    try { await _repo.actualizar(id, activo: activo, rol: rol); await cargar(); return true; }
    on ExcepcionAuth catch(e){ _error=e.mensaje; return false; }
    catch(_){ _error='No se pudo actualizar el usuario.'; return false; }
    finally { _guardando=false; notifyListeners(); }
  }

  Future<bool> crear({
    required String nombre,
    required String correo,
    required String contrasena,
    required String rol,
  }) async {
    _guardando = true;
    _error = null;
    notifyListeners();
    try {
      await _repo.crear(
        nombre: nombre,
        correo: correo,
        contrasena: contrasena,
        rol: rol,
      );
      await cargar();
      return true;
    } on ExcepcionAuth catch (e) {
      _error = e.mensaje;
      return false;
    } catch (_) {
      _error = 'No se pudo crear el usuario.';
      return false;
    } finally {
      _guardando = false;
      notifyListeners();
    }
  }
}
