import '../../auth/modelos/actividad.dart';
import '../../horario/modelos/bloque_horario.dart';

class AvisoResumen {
  const AvisoResumen({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.servicio,
  });

  final int id;
  final String titulo;
  final String mensaje;
  final String servicio;

  factory AvisoResumen.fromJson(Map<String, dynamic> json) {
    return AvisoResumen(
      id: (json['id'] as num?)?.toInt() ?? 0,
      titulo: '${json['titulo'] ?? ''}',
      mensaje: '${json['mensaje'] ?? ''}',
      servicio: '${json['servicio'] ?? ''}',
    );
  }
}

class ResumenInicio {
  const ResumenInicio({
    required this.fecha,
    required this.clasesHoy,
    required this.actividadesPendientes,
    required this.actividadesVencidas,
    required this.recordatoriosSinLeer,
    required this.avisosRecientes,
  });

  final DateTime fecha;
  final List<BloqueHorario> clasesHoy;
  final List<Actividad> actividadesPendientes;
  final int actividadesVencidas;
  final int recordatoriosSinLeer;
  final List<AvisoResumen> avisosRecientes;

  factory ResumenInicio.fromJson(Map<String, dynamic> json) {
    List<T> lista<T>(String clave, T Function(Map<String, dynamic>) map) {
      final valor = json[clave];
      if (valor is! List) return const [];
      return valor
          .whereType<Map>()
          .map((e) => map(Map<String, dynamic>.from(e)))
          .toList();
    }

    return ResumenInicio(
      fecha: DateTime.tryParse('${json['fecha'] ?? ''}')?.toLocal() ??
          DateTime.now(),
      clasesHoy: lista('clases_hoy', BloqueHorario.fromJson),
      actividadesPendientes:
          lista('actividades_pendientes', Actividad.fromJson),
      actividadesVencidas: (json['actividades_vencidas'] as num?)?.toInt() ?? 0,
      recordatoriosSinLeer:
          (json['recordatorios_sin_leer'] as num?)?.toInt() ?? 0,
      avisosRecientes: lista('avisos_recientes', AvisoResumen.fromJson),
    );
  }
}
