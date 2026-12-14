import 'package:flutter_test/flutter_test.dart';
import 'package:integrante_1/core/notificaciones/notificaciones_service.dart';
import 'package:integrante_1/core/notificaciones/preferencias_notificaciones.dart';
import 'package:integrante_1/features/avisos/modelos/aviso.dart';
import 'package:integrante_1/features/avisos/servicios/recordatorio_evento_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificacionesFalso extends NotificacionesService {
  final Map<int, DateTime> programados = {};
  final List<int> cancelados = [];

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
    programados[id] = fecha;
    return true;
  }

  @override
  Future<void> cancelar(int id) async {
    cancelados.add(id);
    programados.remove(id);
  }
}

Aviso aviso({
  int id = 1,
  String titulo = 'Feria de ciencias',
  DateTime? fechaEvento,
  int servicioId = 6,
}) {
  return Aviso(
    id: id,
    titulo: titulo,
    mensaje: 'Ven a la feria de ciencias de la universidad.',
    servicioId: servicioId,
    servicioNombre: 'Eventos universitarios',
    fechaActualizacion: DateTime(2026, 12, 1),
    fechaEvento: fechaEvento,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final ahora = DateTime(2026, 12, 12, 10);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('activa un recordatorio una hora antes del evento', () async {
    final notificaciones = NotificacionesFalso();
    final servicio = RecordatorioEventoService(
      notificaciones: notificaciones,
      reloj: () => ahora,
    );
    final evento = aviso(fechaEvento: ahora.add(const Duration(hours: 2)));

    final activado = await servicio.activar(evento);

    expect(activado, isTrue);
    expect(await servicio.estaActivo(evento.id), isTrue);
    expect(
      notificaciones.programados.values.single,
      ahora.add(const Duration(hours: 1)),
    );
  });

  test('si falta menos de una hora programa cinco minutos antes', () async {
    final notificaciones = NotificacionesFalso();
    final servicio = RecordatorioEventoService(
      notificaciones: notificaciones,
      reloj: () => ahora,
    );
    final evento = aviso(fechaEvento: ahora.add(const Duration(minutes: 30)));

    await servicio.activar(evento);

    expect(
      notificaciones.programados.values.single,
      ahora.add(const Duration(minutes: 25)),
    );
  });

  test('no activa un evento que ya pasó', () async {
    final notificaciones = NotificacionesFalso();
    final servicio = RecordatorioEventoService(
      notificaciones: notificaciones,
      reloj: () => ahora,
    );
    final evento = aviso(
      fechaEvento: ahora.subtract(const Duration(minutes: 1)),
    );

    expect(await servicio.activar(evento), isFalse);
    expect(await servicio.estaActivo(evento.id), isFalse);
  });

  test('desactivar cancela la notificación y olvida el evento', () async {
    final notificaciones = NotificacionesFalso();
    final servicio = RecordatorioEventoService(
      notificaciones: notificaciones,
      reloj: () => ahora,
    );
    final evento = aviso(fechaEvento: ahora.add(const Duration(hours: 3)));
    await servicio.activar(evento);

    await servicio.desactivar(evento.id);

    expect(await servicio.estaActivo(evento.id), isFalse);
    expect(notificaciones.cancelados, contains(400001));
  });

  test('sincronizar cancela eventos eliminados o vencidos', () async {
    final notificaciones = NotificacionesFalso();
    final servicio = RecordatorioEventoService(
      notificaciones: notificaciones,
      reloj: () => ahora,
    );
    final futuro = aviso(
      id: 1,
      fechaEvento: ahora.add(const Duration(hours: 2)),
    );
    final eliminado = aviso(
      id: 2,
      fechaEvento: ahora.add(const Duration(hours: 4)),
    );
    await servicio.activar(futuro);
    await servicio.activar(eliminado);

    await servicio.sincronizar([futuro]);

    expect((await servicio.activos()).keys.toList(), [1]);
    expect(notificaciones.cancelados, contains(400002));
  });

  test('respeta el interruptor general de notificaciones', () async {
    final notificaciones = NotificacionesFalso();
    final preferencias = PreferenciasNotificaciones();
    await preferencias.setGeneral(false);
    final servicio = RecordatorioEventoService(
      notificaciones: notificaciones,
      preferencias: preferencias,
      reloj: () => ahora,
    );
    final evento = aviso(fechaEvento: ahora.add(const Duration(hours: 2)));
    await servicio.activar(evento);

    expect(notificaciones.programados, isEmpty);

    await servicio.sincronizar([evento]);

    expect(notificaciones.cancelados, contains(400001));
    expect(await servicio.estaActivo(evento.id), isTrue);
  });
}
