import '../modelos/bloque_detectado.dart';
import '../modelos/bloque_horario.dart';

abstract class RepositorioHorario {
  Future<List<BloqueHorario>> listar({String? dia, bool hoy = false});
  Future<BloqueHorario> crear(BloqueHorario bloque);
  Future<BloqueHorario> actualizar(BloqueHorario bloque);
  Future<void> eliminar(int id);
  Future<ResultadoAnalisisHorario> analizarFoto({
    required List<int> bytes,
    required String nombreArchivo,
    String? tipoContenido,
  });
  Future<List<BloqueHorario>> guardarBloques(List<BloqueDetectado> bloques);
}
