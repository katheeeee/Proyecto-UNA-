import '../../features/actividades/repositorios/repositorio_actividades.dart';
import '../../features/horario/repositorios/repositorio_horario.dart';
import '../../features/horario/servicios/recordatorios_clase_service.dart';
import '../../features/auth/modelos/actividad.dart';
import '../../features/horario/modelos/bloque_horario.dart';
import 'programador_recordatorios.dart';

class SincronizadorRecordatorios {
  SincronizadorRecordatorios({
    required this.programador,
    required this.repoActividades,
    required this.repoHorario,
    required this.recordatoriosClase,
  });

  final ProgramadorRecordatorios programador;
  final RepositorioActividades repoActividades;
  final RepositorioHorario repoHorario;
  final RecordatoriosClaseService recordatoriosClase;

  Future<void> sincronizarTodo() async {
    List<Actividad> actividades = const [];
    List<BloqueHorario> bloques = const [];
    try {
      actividades = await repoActividades.listar(pendientes: false);
    } catch (_) {}
    try {
      bloques = await repoHorario.listar();
    } catch (_) {}
    await programador.sincronizarActividades(
      actividades.map(_fuenteActividad).toList(),
    );
    await recordatoriosClase.sincronizar(bloques);
  }

  ActividadRecordatorioFuente _fuenteActividad(Actividad a) {
    return ActividadRecordatorioFuente(
      id: a.id,
      titulo: a.titulo,
      curso: a.curso,
      tipo: a.tipo.valorApi,
      fechaEntrega: a.fechaEntrega,
      completada: a.completada,
    );
  }
}
