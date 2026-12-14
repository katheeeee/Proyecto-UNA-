import 'package:timezone/timezone.dart' as tz;

import 'modelos_recordatorio.dart';
import 'notificaciones_service.dart';
import 'preferencias_notificaciones.dart';
import 'recordatorio_store.dart';

class ProgramadorRecordatorios {
  ProgramadorRecordatorios({
    required this.notificaciones,
    RecordatorioStore? store,
    PreferenciasNotificaciones? preferencias,
    DateTime Function()? reloj,
  }) : _store = store ?? RecordatorioStore(),
       _preferencias = preferencias ?? PreferenciasNotificaciones(),
       _reloj = reloj ?? DateTime.now;

  final NotificacionesService notificaciones;
  final RecordatorioStore _store;
  final PreferenciasNotificaciones _preferencias;
  final DateTime Function() _reloj;

  static const String canalActividades = 'unaplus_actividades';
  static const String canalClases = 'unaplus_recordatorios';
  static const String canalServicios = 'unaplus_servicios';

  Future<void> sincronizarActividades(
    List<ActividadRecordatorioFuente> actividades,
  ) async {
    final activo = await _preferencias.categoriaActiva('actividad');
    final usarCinco = await _preferencias.cincoMinutosAntes();
    final items = await _store.cargar();
    final vencidas = await _store.cargarVencidasNotificadas();
    final ahora = _reloj();
    final idsActuales = actividades.map((e) => e.id).toSet();

    for (final entrada in items.values.toList()) {
      if (entrada.tipoOrigen != TipoOrigenRecordatorio.actividad) continue;
      if (!idsActuales.contains(entrada.origenId)) {
        await _cancelarEntrada(entrada);
        items.remove(entrada.clave);
      }
    }

    for (final a in actividades) {
      final existentes = items.values
          .where(
            (e) =>
                e.tipoOrigen == TipoOrigenRecordatorio.actividad &&
                e.origenId == a.id,
          )
          .toList();

      if (!activo || a.completada) {
        for (final e in existentes) {
          await _cancelarEntrada(e);
          items.remove(e.clave);
        }
        continue;
      }

      final reglas = _reglasActividad(a.tipo, usarCinco: usarCinco);
      final clavesEsperadas = <String>{};
      for (final regla in reglas) {
        if (regla == ReglaRecordatorio.vencida) continue;
        final momento = _momentoRegla(regla, a.fechaEntrega);
        if (momento == null) continue;
        final clave = _clave(TipoOrigenRecordatorio.actividad, a.id, regla);
        clavesEsperadas.add(clave);
        if (momento.isAfter(ahora)) {
          final rec = _crearActividadRecordatorio(
            a: a,
            regla: regla,
            momento: momento,
          );
          final previo = items[clave];
          final debeProgramar =
              previo == null ||
              previo.momento != rec.momento ||
              previo.titulo != rec.titulo ||
              previo.cuerpo != rec.cuerpo ||
              previo.estado != EstadoRecordatorio.programado;
          if (debeProgramar) {
            final ok = await _programar(rec);
            items[clave] = rec.copyWith(
              estado: ok ? EstadoRecordatorio.programado : EstadoRecordatorio.cancelado,
            );
          }
        } else {
          final previo = items[clave];
          if (previo != null && previo.estado == EstadoRecordatorio.programado) {
            await notificaciones.cancelar(previo.id);
            items[clave] = previo.copyWith(estado: EstadoRecordatorio.enviado);
          }
        }
      }

      for (final e in existentes) {
        if (!clavesEsperadas.contains(e.clave) && e.regla != ReglaRecordatorio.vencida) {
          await _cancelarEntrada(e);
          items.remove(e.clave);
        }
      }

      if (a.fechaEntrega.isBefore(ahora) || a.fechaEntrega.isAtSameMomentAs(ahora)) {
        final claveVencida = _clave(
          TipoOrigenRecordatorio.actividad,
          a.id,
          ReglaRecordatorio.vencida,
        );
        if (!vencidas.contains(claveVencida)) {
          final rec = _crearActividadRecordatorio(
            a: a,
            regla: ReglaRecordatorio.vencida,
            momento: ahora,
          );
          await notificaciones.mostrarAhora(
            id: rec.id,
            titulo: rec.titulo,
            cuerpo: rec.cuerpo,
            canalId: canalActividades,
            canalNombre: 'Recordatorios de actividades',
            canalDescripcion: 'Avisos antes de la entrega de tus actividades',
          );
          vencidas.add(claveVencida);
          items[claveVencida] = rec.copyWith(estado: EstadoRecordatorio.enviado);
        }
      }
    }

    await _store.guardar(items);
    await _store.guardarVencidasNotificadas(vencidas);
  }

  Future<void> sincronizarClases(List<ClaseRecordatorioFuente> clases) async {
    final activo = await _preferencias.categoriaActiva('clase');
    final items = await _store.cargar();
    final idsActuales = clases.map((e) => e.id.toString()).toSet();

    for (final entrada in items.values.toList()) {
      if (entrada.tipoOrigen != TipoOrigenRecordatorio.clase) continue;
      if (!idsActuales.contains(entrada.origenId) || !activo) {
        await _cancelarEntrada(entrada);
        items.remove(entrada.clave);
      }
    }

    if (!activo) {
      await _store.guardar(items);
      return;
    }

    for (final c in clases) {
      final regla = ReglaRecordatorio.diezMinutosAntes;
      final clave = _clave(TipoOrigenRecordatorio.clase, c.id.toString(), regla);
      final rec = RecordatorioLocal(
        id: idDeterministico(TipoOrigenRecordatorio.clase, c.id.toString(), regla),
        tipoOrigen: TipoOrigenRecordatorio.clase,
        origenId: c.id.toString(),
        regla: regla,
        momento: _reloj(),
        titulo: 'Recordatorio de clase',
        cuerpo: '${c.curso} comienza en 10 minutos. Aula: ${c.aula}',
        estado: EstadoRecordatorio.programado,
      );
      final previo = items[clave];
      final debe = previo == null || previo.cuerpo != rec.cuerpo || previo.titulo != rec.titulo;
      if (debe) {
        await _programarClase(c, rec.id);
        items[clave] = rec;
      }
    }
    await _store.guardar(items);
  }

  Future<void> cancelarPorOrigen(TipoOrigenRecordatorio tipo, String origenId) async {
    final items = await _store.cargar();
    for (final e in items.values.toList()) {
      if (e.tipoOrigen == tipo && e.origenId == origenId) {
        await _cancelarEntrada(e);
        items.remove(e.clave);
      }
    }
    await _store.guardar(items);
  }

  Future<void> reprogramarTodo({
    required List<ActividadRecordatorioFuente> actividades,
    required List<ClaseRecordatorioFuente> clases,
  }) async {
    await sincronizarActividades(actividades);
    await sincronizarClases(clases);
  }

  static int idDeterministico(
    TipoOrigenRecordatorio tipo,
    String origenId,
    ReglaRecordatorio regla,
  ) {
    final base = '${tipo.name}|$origenId|${regla.name}';
    var hash = 0x811c9dc5;
    for (final code in base.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return 100000 + (hash % 900000000);
  }

  List<ReglaRecordatorio> _reglasActividad(String tipo, {required bool usarCinco}) {
    final reglas = <ReglaRecordatorio>[];
    switch (tipo) {
      case 'evaluacion':
        reglas.addAll([
          ReglaRecordatorio.tresDiasAntes,
          ReglaRecordatorio.unDiaAntes,
          ReglaRecordatorio.dosHorasAntes,
        ]);
        break;
      case 'actividad':
        reglas.add(ReglaRecordatorio.unaHoraAntes);
        break;
      case 'tarea':
      default:
        reglas.addAll([
          ReglaRecordatorio.unDiaAntes,
          ReglaRecordatorio.dosHorasAntes,
        ]);
        break;
    }
    if (usarCinco) reglas.add(ReglaRecordatorio.cincoMinutosAntes);
    reglas.add(ReglaRecordatorio.alVencer);
    reglas.add(ReglaRecordatorio.vencida);
    return reglas;
  }

  DateTime? _momentoRegla(ReglaRecordatorio regla, DateTime entrega) {
    switch (regla) {
      case ReglaRecordatorio.unDiaAntes:
        return entrega.subtract(const Duration(days: 1));
      case ReglaRecordatorio.dosHorasAntes:
        return entrega.subtract(const Duration(hours: 2));
      case ReglaRecordatorio.tresDiasAntes:
        return entrega.subtract(const Duration(days: 3));
      case ReglaRecordatorio.unaHoraAntes:
        return entrega.subtract(const Duration(hours: 1));
      case ReglaRecordatorio.cincoMinutosAntes:
        return entrega.subtract(const Duration(minutes: 5));
      case ReglaRecordatorio.alVencer:
        return entrega;
      case ReglaRecordatorio.vencida:
        return entrega;
      case ReglaRecordatorio.salidaCincoMinutosAntes:
      case ReglaRecordatorio.salidaHora:
      case ReglaRecordatorio.aperturaCincoMinutosAntes:
      case ReglaRecordatorio.apertura:
      case ReglaRecordatorio.citaCincoMinutosAntes:
      case ReglaRecordatorio.citaHora:
      case ReglaRecordatorio.diezMinutosAntes:
        return null;
    }
  }

  RecordatorioLocal _crearActividadRecordatorio({
    required ActividadRecordatorioFuente a,
    required ReglaRecordatorio regla,
    required DateTime momento,
  }) {
    final titulo = regla == ReglaRecordatorio.vencida
        ? 'Actividad vencida'
        : (regla == ReglaRecordatorio.alVencer
            ? 'Actividad vence ahora'
            : 'Entrega próxima');
    final cuerpo = regla == ReglaRecordatorio.vencida
        ? '${a.titulo} · ${a.curso} no fue completada'
        : '${a.titulo} · ${a.curso}';
    return RecordatorioLocal(
      id: idDeterministico(TipoOrigenRecordatorio.actividad, a.id, regla),
      tipoOrigen: TipoOrigenRecordatorio.actividad,
      origenId: a.id,
      regla: regla,
      momento: momento,
      titulo: titulo,
      cuerpo: cuerpo,
      estado: EstadoRecordatorio.programado,
    );
  }

  Future<bool> _programar(RecordatorioLocal rec) async {
    final canal = _canalPara(rec.tipoOrigen);
    return notificaciones.programarEn(
      id: rec.id,
      titulo: rec.titulo,
      cuerpo: rec.cuerpo,
      fecha: rec.momento,
      canalId: canal.$1,
      canalNombre: canal.$2,
      canalDescripcion: canal.$3,
    );
  }

  Future<void> _programarClase(ClaseRecordatorioFuente c, int id) async {
    final partes = c.horaInicio.split(':');
    final hora = int.tryParse(partes[0]) ?? 0;
    final minuto = partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0;
    final diaSemana = _diaSemana(c.dia);
    if (diaSemana == null) return;
    final ahora = tz.TZDateTime.now(tz.local);
    var fecha = tz.TZDateTime(
      tz.local,
      ahora.year,
      ahora.month,
      ahora.day,
      hora,
      minuto,
    ).subtract(const Duration(minutes: 10));
    final diasRestantes = (diaSemana - ahora.weekday + 7) % 7;
    fecha = fecha.add(Duration(days: diasRestantes));
    if (!fecha.isAfter(ahora)) {
      fecha = fecha.add(const Duration(days: 7));
    }
    await notificaciones.programarSemanal(
      id: id,
      titulo: 'Recordatorio de clase',
      cuerpo: '${c.curso} comienza en 10 minutos. Aula: ${c.aula}',
      fecha: fecha,
      canalId: canalClases,
      canalNombre: 'Recordatorios de clases',
      canalDescripcion: 'Avisos antes del inicio de tus clases',
    );
  }

  Future<void> _cancelarEntrada(RecordatorioLocal e) async {
    if (e.estado == EstadoRecordatorio.programado) {
      await notificaciones.cancelar(e.id);
    }
  }

  (String, String, String) _canalPara(TipoOrigenRecordatorio tipo) {
    switch (tipo) {
      case TipoOrigenRecordatorio.actividad:
        return (canalActividades, 'Recordatorios de actividades', 'Avisos antes de la entrega de tus actividades');
      case TipoOrigenRecordatorio.clase:
        return (canalClases, 'Recordatorios de clases', 'Avisos antes del inicio de tus clases');
      case TipoOrigenRecordatorio.transporte:
      case TipoOrigenRecordatorio.comedor:
      case TipoOrigenRecordatorio.medico:
      case TipoOrigenRecordatorio.servicioSocial:
        return (canalServicios, 'Recordatorios de servicios', 'Avisos de transporte, comedor y servicios');
    }
  }

  String _clave(TipoOrigenRecordatorio tipo, String origenId, ReglaRecordatorio regla) {
    return '${tipo.name}|$origenId|${regla.name}';
  }

  int? _diaSemana(String dia) {
    const mapa = {
      'Lunes': DateTime.monday,
      'Martes': DateTime.tuesday,
      'Miércoles': DateTime.wednesday,
      'Miercoles': DateTime.wednesday,
      'Jueves': DateTime.thursday,
      'Viernes': DateTime.friday,
      'Sábado': DateTime.saturday,
      'Sabado': DateTime.saturday,
      'Domingo': DateTime.sunday,
    };
    return mapa[dia];
  }
}

class ActividadRecordatorioFuente {
  const ActividadRecordatorioFuente({
    required this.id,
    required this.titulo,
    required this.curso,
    required this.tipo,
    required this.fechaEntrega,
    required this.completada,
  });

  final String id;
  final String titulo;
  final String curso;
  final String tipo;
  final DateTime fechaEntrega;
  final bool completada;
}

class ClaseRecordatorioFuente {
  const ClaseRecordatorioFuente({
    required this.id,
    required this.curso,
    required this.aula,
    required this.dia,
    required this.horaInicio,
  });

  final int id;
  final String curso;
  final String aula;
  final String dia;
  final String horaInicio;
}
