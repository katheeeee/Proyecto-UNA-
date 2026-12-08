import '../../auth/datos/mock_db.dart';
import '../modelos/bloque_horario.dart';
import 'repositorio_horario.dart';

class RepositorioHorarioMock implements RepositorioHorario {
  RepositorioHorarioMock({MockDb? db}) : _db = db ?? MockDb();

  final MockDb _db;

  @override
  Future<List<BloqueHorario>> listar({String? dia, bool hoy = false}) async {
    await Future<void>.delayed(Duration.zero);
    return _db.listarHorario(dia: dia, hoy: hoy);
  }

  @override
  Future<BloqueHorario> crear(BloqueHorario bloque) async {
    await Future<void>.delayed(Duration.zero);
    return _db.crearBloque(bloque);
  }

  @override
  Future<BloqueHorario> actualizar(BloqueHorario bloque) async {
    await Future<void>.delayed(Duration.zero);
    return _db.actualizarBloque(bloque);
  }

  @override
  Future<void> eliminar(int id) async {
    await Future<void>.delayed(Duration.zero);
    _db.eliminarBloque(id);
  }
}
