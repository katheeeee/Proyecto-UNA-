import 'package:flutter_test/flutter_test.dart';
import 'package:integrante_1/features/medico/repositorios/repositorio_medico_mock.dart';
import 'package:integrante_1/features/servicio_social/repositorios/repositorio_servicio_social_mock.dart';
import 'package:integrante_1/features/transporte/repositorios/repositorio_transporte_mock.dart';

void main() {
  group('destinos interprovinciales', () {
    test('crea, edita, desactiva y elimina destinos', () async {
      final repo = RepositorioTransporteMock();

      final creado = await repo.crearDestino(
        provincia: 'Lampa',
        puntoSalida: 'Campus',
        horarios: '07:00',
        orden: 9,
      );

      expect(creado.id, isNotNull);
      var todos = await repo.obtenerInterprovincial(todos: true);
      expect(todos.destinos.any((d) => d.provincia == 'Lampa'), isTrue);

      final inactivo = await repo.actualizarDestino(creado.id!, activo: false);
      expect(inactivo.activo, isFalse);

      final publico = await repo.obtenerInterprovincial();
      expect(publico.destinos.any((d) => d.provincia == 'Lampa'), isFalse);

      todos = await repo.obtenerInterprovincial(todos: true);
      expect(todos.destinos.any((d) => d.provincia == 'Lampa'), isTrue);

      await repo.eliminarDestino(creado.id!);
      todos = await repo.obtenerInterprovincial(todos: true);
      expect(todos.destinos.any((d) => d.provincia == 'Lampa'), isFalse);
    });
  });

  group('servicio médico', () {
    test('actualiza el servicio y administra especialidades y horarios', () async {
      final repo = RepositorioMedicoMock();

      final servicio = await repo.actualizarServicio(
        telefono: '051-999888',
        ubicacion: 'Pabellón B',
      );
      expect(servicio.telefono, '051-999888');
      expect(servicio.ubicacion, 'Pabellón B');

      final especialidad = await repo.crearEspecialidad(
        nombre: 'Odontología',
        icono: 'dentistry',
        orden: 1,
      );
      expect(especialidad.id, isNotNull);

      final horario = await repo.crearHorario(
        diaSemana: 1,
        horaInicio: '08:00',
        horaFin: '12:00',
        especialidadId: especialidad.id,
      );
      expect(horario.diaNombre, 'Lunes');
      expect(horario.especialidadId, especialidad.id);

      var datos = await repo.obtenerServicioMedico();
      expect(
        datos.especialidades.firstWhere((e) => e.id == especialidad.id).horarios,
        isNotEmpty,
      );

      await repo.eliminarHorario(horario.id!);
      datos = await repo.obtenerServicioMedico();
      final especialidades = datos.especialidades
          .where((e) => e.id == especialidad.id)
          .toList();
      expect(especialidades.first.horarios, isEmpty);

      await repo.eliminarEspecialidad(especialidad.id!);
      datos = await repo.obtenerServicioMedico();
      expect(datos.especialidades.any((e) => e.id == especialidad.id), isFalse);
    });
  });

  group('servicio social', () {
    test('actualiza el servicio y administra horarios', () async {
      final repo = RepositorioServicioSocialMock();

      final servicio = await repo.actualizarServicio(
        descripcion: 'Atención a estudiantes',
        telefono: '051-111222',
      );
      expect(servicio.descripcion, 'Atención a estudiantes');
      expect(servicio.telefono, '051-111222');

      final horario = await repo.crearHorario(
        diaSemana: 3,
        horaInicio: '09:30',
        horaFin: '13:00',
      );
      expect(horario.diaNombre, 'Miércoles');

      var datos = await repo.obtener();
      expect(datos.horarios.any((h) => h.id == horario.id), isTrue);

      await repo.eliminarHorario(horario.id!);
      datos = await repo.obtener();
      expect(datos.horarios.any((h) => h.id == horario.id), isFalse);
    });
  });
}
