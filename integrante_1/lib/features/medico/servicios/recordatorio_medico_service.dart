import 'package:timezone/timezone.dart' as tz;

import '../../../core/notificaciones/modelos_recordatorio.dart';
import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/notificaciones/preferencias_notificaciones.dart';
import '../../../core/notificaciones/programador_recordatorios.dart';
import '../modelos/recordatorio_medico.dart';
import 'recordatorio_medico_store.dart';

class RecordatorioMedicoService {
  RecordatorioMedicoService({
    required this.notificaciones,
    RecordatorioMedicoStore? store,
    PreferenciasNotificaciones? preferencias,
    DateTime Function()? reloj,
  }) : _store = store ?? RecordatorioMedicoStore(),
       _preferencias = preferencias ?? PreferenciasNotificaciones(),
       _reloj = reloj ?? DateTime.now;

  final NotificacionesService notificaciones;
  final RecordatorioMedicoStore _store;
  final PreferenciasNotificaciones _preferencias;
  final DateTime Function() _reloj;

  static const String canal = 'unaplus_servicios';

  Future<List<RecordatorioMedico>> listar({String? servicio}) async {
    final items = await _store.cargar();
    if (servicio == null) return items;
    return items.where((e) => e.servicio == servicio).toList();
  }

  Future<void> guardar(RecordatorioMedico item) async {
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
    await _cancelar(id);
  }

  Future<void> cambiarActivo(String id, bool activo) async {
    final items = await _store.cargar();
    final idx = items.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    items[idx] = items[idx].copyWith(activo: activo);
    await _store.guardar(items);
    await sincronizar(items);
  }

  Future<void> sincronizar([List<RecordatorioMedico>? items]) async {
    final lista = items ?? await _store.cargar();
    final ahora = _reloj();
    for (final item in lista) {
      await _cancelar(item.id);
      final categoria = item.servicio == 'social' ? 'servicio_social' : 'medico';
      final habilitado = await _preferencias.categoriaActiva(categoria);
      if (!habilitado || !item.activo) continue;
      if (item.tipo == 'puntual') {
        final fh = item.fechaHora;
        if (fh == null || !fh.isAfter(ahora)) continue;
        await _programarPuntual(item, fh, cincoMinAntes: true);
        await _programarPuntual(item, fh, cincoMinAntes: false);
      } else {
        final dia = item.diaSemana;
        if (dia == null) continue;
        await _programarSemanal(item, dia, cincoMinAntes: true);
        await _programarSemanal(item, dia, cincoMinAntes: false);
      }
    }
  }

  Future<void> _programarPuntual(RecordatorioMedico item, DateTime fh, {required bool cincoMinAntes}) async {
    final ahora = _reloj();
    var cuando = fh;
    if (cincoMinAntes) cuando = cuando.subtract(const Duration(minutes: 5));
    if (!cuando.isAfter(ahora)) return;
    final regla = cincoMinAntes ? ReglaRecordatorio.citaCincoMinutosAntes : ReglaRecordatorio.citaHora;
    final id = ProgramadorRecordatorios.idDeterministico(
      item.servicio == 'social' ? TipoOrigenRecordatorio.servicioSocial : TipoOrigenRecordatorio.medico,
      item.id,
      regla,
    );
    await notificaciones.programarEn(
      id: id,
      titulo: _titulo(item, cincoMinAntes),
      cuerpo: _cuerpo(item, cincoMinAntes),
      fecha: cuando,
      canalId: canal,
      canalNombre: 'Recordatorios de servicios',
      canalDescripcion: 'Avisos de transporte, comedor y servicios',
    );
  }

  Future<void> _programarSemanal(RecordatorioMedico item, int diaSemana, {required bool cincoMinAntes}) async {
    final ahora = tz.TZDateTime.from(_reloj(), tz.local);
    var fecha = tz.TZDateTime(tz.local, ahora.year, ahora.month, ahora.day, item.hora, item.minuto);
    if (cincoMinAntes) fecha = fecha.subtract(const Duration(minutes: 5));
    final diasRestantes = (diaSemana - ahora.weekday + 7) % 7;
    fecha = fecha.add(Duration(days: diasRestantes));
    if (!fecha.isAfter(ahora)) fecha = fecha.add(const Duration(days: 7));
    final regla = cincoMinAntes ? ReglaRecordatorio.citaCincoMinutosAntes : ReglaRecordatorio.citaHora;
    final id = ProgramadorRecordatorios.idDeterministico(
      item.servicio == 'social' ? TipoOrigenRecordatorio.servicioSocial : TipoOrigenRecordatorio.medico,
      '${item.id}-$diaSemana',
      regla,
    );
    await notificaciones.programarSemanal(
      id: id,
      titulo: _titulo(item, cincoMinAntes),
      cuerpo: _cuerpo(item, cincoMinAntes),
      fecha: fecha,
      canalId: canal,
      canalNombre: 'Recordatorios de servicios',
      canalDescripcion: 'Avisos de transporte, comedor y servicios',
    );
  }

  String _titulo(RecordatorioMedico item, bool cincoMinAntes) {
    final nombre = item.servicio == 'social' ? 'Servicio social' : 'Servicio médico';
    return cincoMinAntes ? '$nombre en 5 minutos' : 'Recordatorio: $nombre';
  }

  String _cuerpo(RecordatorioMedico item, bool cincoMinAntes) {
    final nombre = item.servicio == 'social' ? 'servicio social' : 'servicio médico';
    final nota = item.nota.trim();
    final base = cincoMinAntes
        ? 'Tu atención en $nombre es en 5 minutos.'
        : 'Es hora de tu atención en $nombre.';
    return nota.isEmpty ? base : '$base $nota';
  }

  Future<void> _cancelar(String id) async {
    for (final tipo in [TipoOrigenRecordatorio.medico, TipoOrigenRecordatorio.servicioSocial]) {
      for (final regla in [ReglaRecordatorio.citaCincoMinutosAntes, ReglaRecordatorio.citaHora]) {
        await notificaciones.cancelar(ProgramadorRecordatorios.idDeterministico(tipo, id, regla));
        for (var dia = 1; dia <= 7; dia++) {
          await notificaciones.cancelar(ProgramadorRecordatorios.idDeterministico(tipo, '$id-$dia', regla));
        }
      }
    }
  }

  static bool horaValida({required String servicio, required int hora, required int minuto, int? diaSemana}) {
    final total = hora * 60 + minuto;
    if (servicio == 'medico') {
      if (diaSemana != null && (diaSemana < DateTime.monday || diaSemana > DateTime.friday)) return false;
      return total >= 8 * 60 && total <= 18 * 60;
    }
    if (servicio == 'social') {
      if (diaSemana != null && (diaSemana < DateTime.monday || diaSemana > DateTime.friday)) return false;
      return total >= 7 * 60 + 30 && total <= 14 * 60 + 30;
    }
    return false;
  }
}
