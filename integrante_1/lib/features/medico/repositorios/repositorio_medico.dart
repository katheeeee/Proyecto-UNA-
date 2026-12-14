import '../modelos/medico.dart';

abstract class RepositorioMedico {
  Future<RespuestaMedico> obtenerServicioMedico();

  Future<ServicioMedicoInfo> actualizarServicio({
    String? nombre,
    String? ubicacion,
    String? correo,
    String? telefono,
  });

  Future<EspecialidadMedica> crearEspecialidad({
    required String nombre,
    String descripcion = '',
    String icono = 'medical_services',
    int orden = 0,
  });

  Future<EspecialidadMedica> actualizarEspecialidad(
    int id, {
    String? nombre,
    String? descripcion,
    String? icono,
    int? orden,
  });

  Future<void> eliminarEspecialidad(int id);

  Future<HorarioAtencionMedica> crearHorario({
    required int diaSemana,
    required String horaInicio,
    required String horaFin,
    int? especialidadId,
  });

  Future<void> eliminarHorario(int id);
}
