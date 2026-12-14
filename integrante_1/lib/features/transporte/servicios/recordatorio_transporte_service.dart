import 'package:timezone/timezone.dart' as tz;

import '../../../core/notificaciones/modelos_recordatorio.dart';
import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/notificaciones/preferencias_notificaciones.dart';
import '../../../core/notificaciones/programador_recordatorios.dart';
import '../modelos/recordatorio_transporte.dart';
import 'recordatorio_transporte_store.dart';

class RecordatorioTransporteService {
  RecordatorioTransporteService({
    required this.notificaciones,
    RecordatorioTransporteStore? store,
    PreferenciasNotificaciones? preferencias,
    DateTime Function()? reloj,
  }) : _store = store ?? RecordatorioTransporteStore(),
       _preferencias = preferencias ?? PreferenciasNotificaciones(),
       _reloj = reloj ?? DateTime.now;

  final NotificacionesService notificaciones;
  final RecordatorioTransporteStore _store;
  final PreferenciasNotificaciones _preferencias;
  final DateTime Function() _reloj;

  Future<List<RecordatorioTransporte>> listar() => _store.cargar();

  Future<void> guardar(RecordatorioTransporte item) async {
    final items = await _store.cargar();
    final idx = items.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      items[idx] = item;
    } else {
      items.add(item);
    }
    await _store.guardar(items);
    await sincronizar(items);
  }

  Future<void> eliminar(String id) async {
    final items = await _store.cargar();
    items.removeWhere((e) => e.id == id);
    await _store.guardar(items);
    await _cancelarPorId(id);
  }

  Future<void> cambiarActivo(String id, bool activo) async {
    final items = await _store.cargar();
    final idx = items.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    items[idx] = items[idx].copyWith(activo: activo);
    await _store.guardar(items);
    await sincronizar(items);
  }

  Future<void> sincronizar([List<RecordatorioTransporte>? items]) async {
    final lista = items ?? await _store.cargar();
    final habilitado = await _preferencias.categoriaActiva('transporte');
    for (final item in lista) {
      await _cancelarPorId(item.id);
      if (!habilitado || !item.activo || item.dias.isEmpty) continue;
      for (final dia in item.dias) {
        await _programarParaDia(item, dia, cincoMinAntes: true);
        await _programarParaDia(item, dia, cincoMinAntes: false);
      }
    }
  }

  Future<void> _programarParaDia(
    RecordatorioTransporte item,
    int diaSemana, {
    required bool cincoMinAntes,
  }) async {
    final ahora = tz.TZDateTime.from(_reloj(), tz.local);
    var fecha = tz.TZDateTime(
      tz.local,
      ahora.year,
      ahora.month,
      ahora.day,
      item.hora,
      item.minuto,
    );
    if (cincoMinAntes) {
      fecha = fecha.subtract(const Duration(minutes: 5));
    }
    final diasRestantes = (diaSemana - ahora.weekday + 7) % 7;
    fecha = fecha.add(Duration(days: diasRestantes));
    if (!fecha.isAfter(ahora)) {
      fecha = fecha.add(const Duration(days: 7));
    }
    final regla = cincoMinAntes
        ? ReglaRecordatorio.salidaCincoMinutosAntes
        : ReglaRecordatorio.salidaHora;
    final id = ProgramadorRecordatorios.idDeterministico(
      TipoOrigenRecordatorio.transporte,
      '${item.id}-$diaSemana',
      regla,
    );
    await notificaciones.programarSemanal(
      id: id,
      titulo: 'Recordatorio de tu salida',
      cuerpo: '${item.rutaNombre}, ${item.paraderoNombre}',
      fecha: fecha,
      canalId: 'unaplus_servicios',
      canalNombre: 'Recordatorios de servicios',
      canalDescripcion: 'Avisos de transporte, comedor y servicios',
    );
  }

  Future<void> _cancelarPorId(String id) async {
    for (var dia = 1; dia <= 7; dia++) {
      await notificaciones.cancelar(
        ProgramadorRecordatorios.idDeterministico(
          TipoOrigenRecordatorio.transporte,
          '$id-$dia',
          ReglaRecordatorio.salidaCincoMinutosAntes,
        ),
      );
      await notificaciones.cancelar(
        ProgramadorRecordatorios.idDeterministico(
          TipoOrigenRecordatorio.transporte,
          '$id-$dia',
          ReglaRecordatorio.salidaHora,
        ),
      );
    }
  }
}
