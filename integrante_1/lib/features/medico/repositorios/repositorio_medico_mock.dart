import '../../auth/datos/mock_db.dart';
import '../modelos/medico.dart';
import 'repositorio_medico.dart';

class RepositorioMedicoMock implements RepositorioMedico {
  RepositorioMedicoMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;

  @override
  Future<RespuestaMedico> obtenerServicioMedico() async {
    return _db.servicioMedico();
  }
}
