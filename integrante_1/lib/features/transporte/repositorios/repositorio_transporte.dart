import '../modelos/destino_interprovincial.dart';

abstract class RepositorioTransporte {
  Future<RespuestaInterprovincial> obtenerInterprovincial();
}
