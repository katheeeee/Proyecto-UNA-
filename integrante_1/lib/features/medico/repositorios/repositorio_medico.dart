import '../modelos/medico.dart';

abstract class RepositorioMedico {
  Future<RespuestaMedico> obtenerServicioMedico();
}
