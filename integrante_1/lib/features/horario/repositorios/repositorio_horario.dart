import '../modelos/bloque_horario.dart';

abstract class RepositorioHorario {
  Future<List<BloqueHorario>> listar({String? dia, bool hoy = false});
  Future<BloqueHorario> crear(BloqueHorario bloque);
  Future<BloqueHorario> actualizar(BloqueHorario bloque);
  Future<void> eliminar(int id);
}
