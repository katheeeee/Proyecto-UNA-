import '../../auth/datos/mock_db.dart';
import '../modelos/servicio_social.dart';
import 'repositorio_servicio_social.dart';

class RepositorioServicioSocialMock implements RepositorioServicioSocial {
  RepositorioServicioSocialMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;

  ServicioSocialInfo? _servicio;
  List<HorarioAtencionSocialModel>? _horarios;

  void _asegurarDatos() {
    if (_servicio != null) return;
    final datos = _db.servicioSocial();
    _servicio = datos.servicio;
    _horarios = List.of(datos.horarios);
  }

  @override
  Future<RespuestaServicioSocial> obtener() async {
    _asegurarDatos();
    return RespuestaServicioSocial(
      servicio: _servicio,
      horarios: List.of(_horarios!),
    );
  }

  @override
  Future<ServicioSocialInfo> actualizarServicio({
    String? nombre,
    String? descripcion,
    String? ubicacion,
    String? correo,
    String? telefono,
  }) async {
    _asegurarDatos();
    final nuevo = _servicio!.copyWith(
      nombre: nombre,
      descripcion: descripcion,
      ubicacion: ubicacion,
      correo: correo,
      telefono: telefono,
    );
    _servicio = nuevo;
    return nuevo;
  }

  @override
  Future<HorarioAtencionSocialModel> crearHorario({
    required int diaSemana,
    required String horaInicio,
    required String horaFin,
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
    var siguiente = 1;
    for (final h in _horarios!) {
      final id = h.id ?? 0;
      if (id >= siguiente) siguiente = id + 1;
    }
    final nuevo = HorarioAtencionSocialModel(
      id: siguiente,
      diaSemana: diaSemana,
      diaNombre: nombres[diaSemana] ?? '',
      horaInicio: horaInicio,
      horaFin: horaFin,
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
