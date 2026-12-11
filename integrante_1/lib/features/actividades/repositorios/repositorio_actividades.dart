import '../../auth/modelos/actividad.dart';

abstract class RepositorioActividades {
  Future<List<Actividad>> listar({bool pendientes = false});
  Future<Actividad> crear(Actividad actividad);
  Future<Actividad> actualizar(Actividad actividad);
  Future<void> eliminar(int id);
}
