import '../modelos/servicio_social.dart';

abstract class RepositorioServicioSocial {
  Future<RespuestaServicioSocial> obtener();
}
