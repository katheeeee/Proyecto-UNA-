import '../modelos/resumen_inicio.dart';

abstract class RepositorioInicio {
  Future<ResumenInicio> obtenerResumen();
}
