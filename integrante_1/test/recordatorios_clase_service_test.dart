import 'package:flutter_test/flutter_test.dart';
import 'package:integrante_1/core/notificaciones/notificaciones_service.dart';
import 'package:integrante_1/features/horario/modelos/bloque_horario.dart';
import 'package:integrante_1/features/horario/servicios/recordatorios_clase_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NotificacionesFake extends NotificacionesService {
  bool permiso = true;
  final List<int> activados = [];
  final List<int> desactivados = [];

  @override
  Future<bool> solicitarPermiso() async => permiso;

  @override
  Future<void> activarRecordatorio({
    required int id,
    required String curso,
    required String aula,
    required String dia,
    required String horaInicio,
  }) async {
    activados.add(id);
  }

  @override
  Future<void> desactivarRecordatorio(int id) async {
    desactivados.add(id);
  }
}

BloqueHorario _bloque(int id) {
  return BloqueHorario(
    id: id,
    curso: 'Matemática',
    aula: 'Aula 12',
    docente: 'Docente',
    dia: 'Lunes',
    horaInicio: '08:00',
    horaFin: '10:00',
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('activar programa la notificación y guarda el id', () async {
    final notificaciones = _NotificacionesFake();
    final servicio = RecordatoriosClaseService(notificaciones);

    expect(await servicio.activar(_bloque(7)), isTrue);

    expect(notificaciones.activados, [1007]);
    expect(await servicio.activos(), {7});
  });

  test('activar sin permiso no programa ni guarda', () async {
    final notificaciones = _NotificacionesFake()..permiso = false;
    final servicio = RecordatoriosClaseService(notificaciones);

    expect(await servicio.activar(_bloque(7)), isFalse);

    expect(notificaciones.activados, isEmpty);
    expect(await servicio.activos(), isEmpty);
  });

  test('sincronizar reprograma activos y elimina huérfanos', () async {
    SharedPreferences.setMockInitialValues({
      'recordatorios_clase': ['7', '99'],
    });
    final notificaciones = _NotificacionesFake();
    final servicio = RecordatoriosClaseService(notificaciones);

    final activos = await servicio.sincronizar([_bloque(7)]);

    expect(activos, {7});
    expect(notificaciones.activados, [1007]);
    expect(notificaciones.desactivados, [1099]);
    expect(await servicio.activos(), {7});
  });

  test('desactivar cancela la notificación y quita el id', () async {
    SharedPreferences.setMockInitialValues({
      'recordatorios_clase': ['7'],
    });
    final notificaciones = _NotificacionesFake();
    final servicio = RecordatoriosClaseService(notificaciones);

    await servicio.desactivar(7);

    expect(notificaciones.desactivados, [1007]);
    expect(await servicio.activos(), isEmpty);
  });
}
