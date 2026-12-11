import '../../auth/datos/mock_db.dart';
import '../modelos/bloque_detectado.dart';
import '../modelos/bloque_horario.dart';
import 'repositorio_horario.dart';

class RepositorioHorarioMock implements RepositorioHorario {
  RepositorioHorarioMock({MockDb? db}) : _db = db ?? MockDb();

  final MockDb _db;

  @override
  Future<List<BloqueHorario>> listar({String? dia, bool hoy = false}) async {
    await Future<void>.delayed(Duration.zero);
    return _db.listarHorario(dia: dia, hoy: hoy);
  }

  @override
  Future<BloqueHorario> crear(BloqueHorario bloque) async {
    await Future<void>.delayed(Duration.zero);
    return _db.crearBloque(bloque);
  }

  @override
  Future<BloqueHorario> actualizar(BloqueHorario bloque) async {
    await Future<void>.delayed(Duration.zero);
    return _db.actualizarBloque(bloque);
  }

  @override
  Future<void> eliminar(int id) async {
    await Future<void>.delayed(Duration.zero);
    _db.eliminarBloque(id);
  }

  @override
  Future<ResultadoAnalisisHorario> analizarFoto({
    required List<int> bytes,
    required String nombreArchivo,
    String? tipoContenido,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return ResultadoAnalisisHorario(
      bloques: [
        BloqueDetectado(
          curso: 'Ingeniería de Software',
          codigo: 'SIS301',
          grupo: 'A',
          dia: 'Lunes',
          horaInicio: '07:00',
          horaFin: '09:00',
          aula: 'Lab 2',
          confianza: 'alta',
        ),
        BloqueDetectado(
          curso: 'Redes de Computadoras',
          codigo: 'SIS305',
          grupo: 'B',
          dia: 'Miércoles',
          horaInicio: '09:00',
          horaFin: '11:00',
          aula: null,
          confianza: 'media',
        ),
      ],
      advertencias: const [],
    );
  }

  @override
  Future<List<BloqueHorario>> guardarBloques(
    List<BloqueDetectado> bloques,
  ) async {
    await Future<void>.delayed(Duration.zero);
    final convertidos = bloques
        .map(
          (b) => BloqueHorario(
            id: 0,
            curso: b.curso,
            aula: b.aula ?? '',
            docente: '',
            dia: _capitalizarDia(b.dia),
            horaInicio: b.horaInicio,
            horaFin: b.horaFin,
          ),
        )
        .toList();
    return _db.reemplazarHorario(convertidos);
  }

  String _capitalizarDia(String dia) {
    final d = dia.trim().toLowerCase();
    if (d.isEmpty) return dia;
    return d[0].toUpperCase() + d.substring(1);
  }
}
