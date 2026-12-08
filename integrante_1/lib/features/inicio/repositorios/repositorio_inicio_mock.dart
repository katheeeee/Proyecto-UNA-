import '../../auth/datos/mock_db.dart';
import '../modelos/resumen_inicio.dart';
import 'repositorio_inicio.dart';

class RepositorioInicioMock implements RepositorioInicio {
  RepositorioInicioMock({MockDb? db}) : _db = db ?? MockDb();

  final MockDb _db;

  @override
  Future<ResumenInicio> obtenerResumen() async {
    await Future<void>.delayed(Duration.zero);
    return _db.resumenInicio();
  }
}
