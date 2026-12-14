import '../../auth/datos/mock_db.dart';
import '../modelos/medico.dart';
import 'repositorio_medico.dart';

class RepositorioMedicoMock implements RepositorioMedico {
  RepositorioMedicoMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;

  ServicioMedicoInfo? _servicio;
  List<EspecialidadMedica>? _especialidades;
  List<HorarioAtencionMedica>? _horarios;

  void _asegurarDatos() {
    if (_servicio != null) return;
    final datos = _db.servicioMedico();
    _servicio = datos.servicio;
    _especialidades = List.of(datos.especialidades);
    _horarios = List.of(datos.horarios);
  }

  int _siguienteId(Iterable<int?> ids) {
    var siguiente = 1;
    for (final id in ids) {
      if (id != null && id >= siguiente) siguiente = id + 1;
    }
    return siguiente;
  }

  @override
  Future<RespuestaMedico> obtenerServicioMedico() async {
    _asegurarDatos();
    final especialidades = _especialidades!
        .map(
          (e) => e.copyWith(
            horarios: _horarios!
                .where((h) => h.especialidadId == e.id)
                .toList(),
          ),
        )
        .toList();
    return RespuestaMedico(
      servicio: _servicio,
      horarios: _horarios!
          .where((h) => h.especialidadId == null)
          .toList(),
      especialidades: especialidades,
    );
  }

  @override
  Future<ServicioMedicoInfo> actualizarServicio({
    String? nombre,
    String? ubicacion,
    String? correo,
    String? telefono,
  }) async {
    _asegurarDatos();
    final actual = _servicio!;
    final nuevo = actual.copyWith(
      nombre: nombre,
      ubicacion: ubicacion,
      correo: correo,
      telefono: telefono,
    );
    _servicio = nuevo;
    return nuevo;
  }

  @override
  Future<EspecialidadMedica> crearEspecialidad({
    required String nombre,
    String descripcion = '',
    String icono = 'medical_services',
    int orden = 0,
  }) async {
    _asegurarDatos();
    final nueva = EspecialidadMedica(
      id: _siguienteId(_especialidades!.map((e) => e.id)),
      nombre: nombre,
      descripcion: descripcion,
      icono: icono,
      orden: orden,
    );
    _especialidades!.add(nueva);
    return nueva;
  }

  @override
  Future<EspecialidadMedica> actualizarEspecialidad(
    int id, {
    String? nombre,
    String? descripcion,
    String? icono,
    int? orden,
  }) async {
    _asegurarDatos();
    final indice = _especialidades!.indexWhere((e) => e.id == id);
    final nuevo = _especialidades![indice].copyWith(
      nombre: nombre,
      descripcion: descripcion,
      icono: icono,
      orden: orden,
    );
    _especialidades![indice] = nuevo;
    return nuevo;
  }

  @override
  Future<void> eliminarEspecialidad(int id) async {
    _asegurarDatos();
    _especialidades!.removeWhere((e) => e.id == id);
    _horarios!.removeWhere((h) => h.especialidadId == id);
  }

  @override
  Future<HorarioAtencionMedica> crearHorario({
    required int diaSemana,
    required String horaInicio,
    required String horaFin,
    int? especialidadId,
  }) async {
    _asegurarDatos();
    const nombres = {
      1: 'Lunes',
      2: 'Martes',
      3: 'Miércoles',
      4: 'Jueves',
      5: 'Viernes',
      6: 'Sábado',
      7: 'Domingo',
    };
    final nuevo = HorarioAtencionMedica(
      id: _siguienteId(_horarios!.map((h) => h.id)),
      diaSemana: diaSemana,
      diaNombre: nombres[diaSemana] ?? '',
      horaInicio: horaInicio,
      horaFin: horaFin,
      especialidadId: especialidadId,
    );
    _horarios!.add(nuevo);
    return nuevo;
  }

  @override
  Future<void> eliminarHorario(int id) async {
    _asegurarDatos();
    _horarios!.removeWhere((h) => h.id == id);
  }
}
