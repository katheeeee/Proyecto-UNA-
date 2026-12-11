import '../../auth/datos/mock_db.dart';
import '../modelos/destino_interprovincial.dart';
import 'repositorio_transporte.dart';

class RepositorioTransporteMock implements RepositorioTransporte {
  RepositorioTransporteMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;

  @override
  Future<RespuestaInterprovincial> obtenerInterprovincial() async =>
      _db.transporteInterprovincial();
}
