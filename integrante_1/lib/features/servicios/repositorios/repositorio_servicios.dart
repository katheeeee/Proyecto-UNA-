import '../modelos/servicio.dart';

abstract class RepositorioServicios {
  Future<List<Servicio>> listar({String? categoria, bool todos = false});
  Future<Servicio> obtener(int id);
  Future<Servicio> crear(Servicio servicio);
  Future<Servicio> actualizar(Servicio servicio);
}
