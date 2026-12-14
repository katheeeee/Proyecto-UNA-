import 'package:flutter_test/flutter_test.dart';
import 'package:integrante_1/core/notificaciones/notificaciones_service.dart';
import 'package:integrante_1/core/notificaciones/preferencias_notificaciones.dart';
import 'package:integrante_1/core/notificaciones/programador_recordatorios.dart';
import 'package:integrante_1/core/notificaciones/recordatorio_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeNotificaciones extends NotificacionesService {
  final List<Map<String, Object?>> programadas = [];
  final List<Map<String, Object?>> mostradas = [];
  final List<int> canceladas = [];
  bool permiso = true;
  bool exactas = false;

  @override
  Future<void> inicializar() async {}

  @override
  Future<bool> solicitarPermiso() async => permiso;

  @override
  Future<bool> solicitarPermisoAlarmasExactas() async => exactas;

  @override
  Future<bool> alarmasExactasPermitidas() async => exactas;

  @override
  Future<bool> notificacionesPermitidas() async => permiso;

  @override
  Future<bool> programarEn({
    required int id,
    required String titulo,
    required String cuerpo,
    required DateTime fecha,
    required String canalId,
    required String canalNombre,
    required String canalDescripcion,
  }) async {
    programadas.add({
      'id': id,
      'titulo': titulo,
      'cuerpo': cuerpo,
      'fecha': fecha,
      'canalId': canalId,
    });
    return true;
  }

  @override
  Future<bool> programarSemanal({
    required int id,
    required String titulo,
    required String cuerpo,
    required dynamic fecha,
    required String canalId,
    required String canalNombre,
    required String canalDescripcion,
  }) async {
    programadas.add({
      'id': id,
      'titulo': titulo,
      'cuerpo': cuerpo,
      'fecha': fecha,
      'canalId': canalId,
      'semanal': true,
    });
    return true;
  }

  @override
  Future<void> mostrarAhora({
    required int id,
    required String titulo,
    required String cuerpo,
    String canalId = 'unaplus_push',
    String canalNombre = 'Avisos UNA+',
    String canalDescripcion = 'Avisos y notificaciones de UNA+',
  }) async {
    mostradas.add({'id': id, 'titulo': titulo, 'cuerpo': cuerpo});
  }

  @override
  Future<void> cancelar(int id) async {
    canceladas.add(id);
  }
}

ActividadRecordatorioFuente actividad({
  String id = '1',
  String tipo = 'tarea',
  DateTime? entrega,
  bool completada = false,
}) {
  return ActividadRecordatorioFuente(
    id: id,
    titulo: 'Tarea 1',
    curso: 'Matematica',
    tipo: tipo,
    fechaEntrega: entrega ?? DateTime(2026, 12, 20, 10, 0),
    completada: completada,
  );
}

void main() {
  late FakeNotificaciones notificaciones;
  late PreferenciasNotificaciones prefs;
  late ProgramadorRecordatorios programador;
  late DateTime ahora;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    notificaciones = FakeNotificaciones();
    prefs = PreferenciasNotificaciones();
    ahora = DateTime(2026, 12, 10, 8, 0);
    programador = ProgramadorRecordatorios(
      notificaciones: notificaciones,
      store: RecordatorioStore(),
      preferencias: prefs,
      reloj: () => ahora,
    );
  });

  test('actividad con tiempo de sobra programa reglas por defecto de tarea', () async {
    await programador.sincronizarActividades([actividad()]);
    final reglas = notificaciones.programadas.map((e) => e['titulo']).toList();
    expect(notificaciones.programadas.length, 3);
    expect(reglas.where((e) => e == 'Entrega próxima').length, 2);
    expect(reglas.where((e) => e == 'Actividad vence ahora').length, 1);
  });

  test('evaluacion con tiempo de sobra programa 3 reglas mas al vencer', () async {
    await programador.sincronizarActividades([actividad(tipo: 'evaluacion')]);
    expect(notificaciones.programadas.length, 4);
  });

  test('actividad muy proxima omite reglas pasadas y programa al vencer', () async {
    final entrega = ahora.add(const Duration(hours: 1));
    await programador.sincronizarActividades([actividad(entrega: entrega, tipo: 'tarea')]);
    expect(notificaciones.programadas.length, 1);
    expect(notificaciones.programadas.single['titulo'], 'Actividad vence ahora');
  });

  test('actividad vencida no completada muestra una sola notificacion', () async {
    final entrega = ahora.subtract(const Duration(hours: 1));
    await programador.sincronizarActividades([actividad(entrega: entrega)]);
    await programador.sincronizarActividades([actividad(entrega: entrega)]);
    expect(notificaciones.mostradas.length, 1);
    expect(notificaciones.mostradas.single['titulo'], 'Actividad vencida');
  });

  test('marcar completada cancela pendientes', () async {
    await programador.sincronizarActividades([actividad()]);
    final ids = notificaciones.programadas.map((e) => e['id'] as int).toList();
    notificaciones.programadas.clear();
    await programador.sincronizarActividades([actividad(completada: true)]);
    expect(notificaciones.canceladas.toSet(), ids.toSet());
  });

  test('cambiar fecha reprograma sin duplicados', () async {
    await programador.sincronizarActividades([actividad()]);
    final antes = notificaciones.programadas.length;
    notificaciones.programadas.clear();
    await programador.sincronizarActividades([
      actividad(entrega: DateTime(2026, 12, 21, 10, 0)),
    ]);
    expect(notificaciones.programadas.length, antes);
    final ids = notificaciones.programadas.map((e) => e['id']).toSet();
    expect(ids.length, notificaciones.programadas.length);
  });

  test('cinco minutos antes solo si preferencia activa', () async {
    await prefs.setCincoMinutosAntes(true);
    await programador.sincronizarActividades([actividad()]);
    expect(notificaciones.programadas.length, 4);
  });
}
