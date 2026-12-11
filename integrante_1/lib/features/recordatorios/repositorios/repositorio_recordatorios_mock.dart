import '../../auth/datos/mock_db.dart';
import '../modelos/recordatorio.dart';
import 'repositorio_recordatorios.dart';

class RepositorioRecordatoriosMock implements RepositorioRecordatorios {
  RepositorioRecordatoriosMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;

  @override
  Future<List<Recordatorio>> listar({bool pendientes = false}) async {
    await Future<void>.delayed(Duration.zero);
    return _db.listarRecordatorios(pendientes: pendientes);
  }

  @override
  Future<Recordatorio> marcarLeido(int id) async {
    await Future<void>.delayed(Duration.zero);
    return _db.marcarRecordatorioLeido(id);
  }

  @override
  Future<int> marcarTodosLeidos() async {
    await Future<void>.delayed(Duration.zero);
    return _db.marcarTodosRecordatoriosLeidos();
  }

  @override
  Future<void> registrarDispositivo(String token, {String plataforma = 'android'}) async {}

  @override
  Future<void> eliminarDispositivo(String token) async {}
}
