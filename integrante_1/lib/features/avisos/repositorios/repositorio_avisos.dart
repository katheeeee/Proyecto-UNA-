import '../modelos/aviso.dart';
import '../modelos/imagen_aviso.dart';

abstract class RepositorioAvisos {
  Future<List<Aviso>> listar({String? servicio});
  Future<Aviso> crear({
    required String titulo,
    required String mensaje,
    required String servicio,
    DateTime? fechaEvento,
    ImagenAviso? imagen,
  });
  Future<Aviso> actualizar(
    int id, {
    String? titulo,
    String? mensaje,
    String? servicio,
    DateTime? fechaEvento,
    bool actualizarFechaEvento = false,
    ImagenAviso? imagen,
    bool quitarImagen = false,
  });
  Future<void> eliminar(int id);
}
