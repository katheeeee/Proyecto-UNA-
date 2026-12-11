import '../../auth/datos/mock_db.dart';
import '../modelos/servicio_social.dart';
import 'repositorio_servicio_social.dart';

class RepositorioServicioSocialMock implements RepositorioServicioSocial {
  RepositorioServicioSocialMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;

  @override
  Future<RespuestaServicioSocial> obtener() async => _db.servicioSocial();
}
