import '../../auth/datos/mock_db.dart';
import '../../auth/modelos/actividad.dart';
import 'repositorio_actividades.dart';

class RepositorioActividadesMock implements RepositorioActividades {
  RepositorioActividadesMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;

  @override
  Future<List<Actividad>> listar({bool pendientes = false}) async {
    await Future<void>.delayed(Duration.zero);
    return pendientes ? _db.actividadesPendientes() : _db.actividadesTodas();
  }

  @override
  Future<Actividad> crear(Actividad actividad) async {
    await Future<void>.delayed(Duration.zero);
    return _db.crearActividad(actividad);
  }

  @override
  Future<Actividad> actualizar(Actividad actividad) async {
    await Future<void>.delayed(Duration.zero);
    return _db.actualizarActividad(actividad);
  }

  @override
  Future<void> eliminar(int id) async {
    await Future<void>.delayed(Duration.zero);
    _db.eliminarActividad('$id');
  }
}
