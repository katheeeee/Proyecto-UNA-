import 'package:timezone/timezone.dart' as tz;

import '../../../core/notificaciones/modelos_recordatorio.dart';
import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/notificaciones/preferencias_notificaciones.dart';
import '../../../core/notificaciones/programador_recordatorios.dart';
import '../modelos/preferencia_comedor.dart';
import 'recordatorio_comedor_store.dart';

class RecordatorioComedorService {
  RecordatorioComedorService({
    required this.notificaciones,
    RecordatorioComedorStore? store,
    PreferenciasNotificaciones? preferencias,
    DateTime Function()? reloj,
  }) : _store = store ?? RecordatorioComedorStore(),
       _preferencias = preferencias ?? PreferenciasNotificaciones(),
       _reloj = reloj ?? DateTime.now;

  final NotificacionesService notificaciones;
  final RecordatorioComedorStore _store;
  final PreferenciasNotificaciones _preferencias;
  final DateTime Function() _reloj;

  Future<PreferenciaComedor> obtener() => _store.cargar();

  Future<void> guardar(PreferenciaComedor pref) async {
    await _store.guardar(pref);
  }

  Future<void> sincronizar({required Map<String, String> horarios}) async {
    final pref = await _store.cargar();
    final activo = await _preferencias.categoriaActiva('comedor');
    for (final turno in const ['desayuno', 'almuerzo', 'cena']) {
      await _cancelarTurno(turno);
    }
    if (!activo || pref.ninguno) return;
    final rango = horarios[pref.turno];
    final inicio = _parseHora(rango, inicio: true, turno: pref.turno);
    if (inicio == null) return;
    for (var dia = DateTime.monday; dia <= DateTime.friday; dia++) {
      await _programar(pref.turno, dia, inicio, cincoMinAntes: true);
      await _programar(pref.turno, dia, inicio, cincoMinAntes: false);
    }
  }

  Future<void> _programar(String turno, int diaSemana, _Hora hm, {required bool cincoMinAntes}) async {
    final ahora = tz.TZDateTime.from(_reloj(), tz.local);
    var fecha = tz.TZDateTime(tz.local, ahora.year, ahora.month, ahora.day, hm.hora, hm.minuto);
    if (cincoMinAntes) fecha = fecha.subtract(const Duration(minutes: 5));
    final diasRestantes = (diaSemana - ahora.weekday + 7) % 7;
    fecha = fecha.add(Duration(days: diasRestantes));
    if (!fecha.isAfter(ahora)) fecha = fecha.add(const Duration(days: 7));
    final regla = cincoMinAntes
        ? ReglaRecordatorio.aperturaCincoMinutosAntes
        : ReglaRecordatorio.apertura;
    final id = ProgramadorRecordatorios.idDeterministico(
      TipoOrigenRecordatorio.comedor,
      '$turno-$diaSemana',
      regla,
    );
    final nombreTurno = turno[0].toUpperCase() + turno.substring(1);
    await notificaciones.programarSemanal(
      id: id,
      titulo: cincoMinAntes ? 'Comedor en 5 minutos' : 'Comedor abierto',
      cuerpo: cincoMinAntes
          ? '$nombreTurno: abre en 5 minutos.'
          : '$nombreTurno: ya está atendiendo.',
      fecha: fecha,
      canalId: 'unaplus_servicios',
      canalNombre: 'Recordatorios de servicios',
      canalDescripcion: 'Avisos de transporte, comedor y servicios',
    );
  }

  Future<void> _cancelarTurno(String turno) async {
    for (var dia = DateTime.monday; dia <= DateTime.sunday; dia++) {
      await notificaciones.cancelar(
        ProgramadorRecordatorios.idDeterministico(
          TipoOrigenRecordatorio.comedor,
          '$turno-$dia',
          ReglaRecordatorio.aperturaCincoMinutosAntes,
        ),
      );
      await notificaciones.cancelar(
        ProgramadorRecordatorios.idDeterministico(
          TipoOrigenRecordatorio.comedor,
          '$turno-$dia',
          ReglaRecordatorio.apertura,
        ),
      );
    }
  }

  _Hora? _parseHora(String? rango, {required bool inicio, required String turno}) {
    if (rango != null && rango.contains('-')) {
      final partes = rango.split('-');
      final txt = inicio ? partes.first : partes.last;
      final p = txt.split(':');
      if (p.length == 2) {
        final h = int.tryParse(p[0]);
        final m = int.tryParse(p[1]);
        if (h != null && m != null) return _Hora(h, m);
      }
    }
    if (turno == 'desayuno') return const _Hora(6, 30);
    if (turno == 'almuerzo') return const _Hora(11, 30);
    return null;
  }
}

class _Hora {
  const _Hora(this.hora, this.minuto);
  final int hora;
  final int minuto;
}
