import '../modelos/aviso.dart';

abstract class RepositorioAvisos {
  Future<List<Aviso>> listar({String? servicio});
  Future<Aviso> crear({required String titulo, required String mensaje, required String servicio});
  Future<Aviso> actualizar(int id, {String? titulo, String? mensaje, String? servicio});
  Future<void> eliminar(int id);
}
