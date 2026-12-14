import '../modelos/destino_interprovincial.dart';

abstract class RepositorioTransporte {
  Future<RespuestaInterprovincial> obtenerInterprovincial({bool todos = false});

  Future<DestinoInterprovincial> crearDestino({
    required String provincia,
    String puntoSalida = '',
    String horarios = '',
    String descripcion = '',
    int orden = 0,
    bool activo = true,
  });

  Future<DestinoInterprovincial> actualizarDestino(
    int id, {
    String? provincia,
    String? puntoSalida,
    String? horarios,
    String? descripcion,
    int? orden,
    bool? activo,
  });

  Future<void> eliminarDestino(int id);
}
