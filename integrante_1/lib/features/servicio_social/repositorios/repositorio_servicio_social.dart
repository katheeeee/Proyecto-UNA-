import '../modelos/servicio_social.dart';

abstract class RepositorioServicioSocial {
  Future<RespuestaServicioSocial> obtener();

  Future<ServicioSocialInfo> actualizarServicio({
    String? nombre,
    String? descripcion,
    String? ubicacion,
    String? correo,
    String? telefono,
  });

  Future<HorarioAtencionSocialModel> crearHorario({
    required int diaSemana,
    required String horaInicio,
    required String horaFin,
  });

  Future<void> eliminarHorario(int id);
}
