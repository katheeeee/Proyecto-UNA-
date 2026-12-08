import '../../horario/modelos/bloque_horario.dart';
import '../../inicio/modelos/resumen_inicio.dart';
import '../modelos/actividad.dart';
import '../modelos/usuario.dart';

class MockDb {
  MockDb({DateTime? ahora}) {
    final referencia = ahora ?? DateTime.now();
    _usuarios[normalizarCorreo(usuarioPrueba.correo)] = usuarioPrueba;
    _contrasenas[normalizarCorreo(usuarioPrueba.correo)] = contrasenaPrueba;
    _actividades.addAll(_crearActividades(referencia));
    _horario.addAll(_crearHorario());
  }

  final Usuario usuarioPrueba = const Usuario(
    id: '1',
    nombreCompleto: 'Ana Quispe Mamani',
    correo: 'ana@est.unap.edu.pe',
    escuelaProfesional: 'Ingeniería de Sistemas',
  );

  static const String contrasenaPrueba = 'UnapDemo2026';

  final Map<String, Usuario> _usuarios = {};
  final Map<String, String> _contrasenas = {};
  final List<Actividad> _actividades = [];
  final List<BloqueHorario> _horario = [];
  int _siguienteId = 2;
  int _siguienteBloqueId = 100;

  String normalizarCorreo(String correo) => correo.trim().toLowerCase();

  Usuario? buscarPorCorreo(String correo) {
    return _usuarios[normalizarCorreo(correo)];
  }

  bool existeCorreo(String correo) {
    return _usuarios.containsKey(normalizarCorreo(correo));
  }

  bool validarContrasena(String correo, String contrasena) {
    return _contrasenas[normalizarCorreo(correo)] == contrasena;
  }

  Usuario? buscarPorId(String id) {
    for (final usuario in _usuarios.values) {
      if (usuario.id == id) {
        return usuario;
      }
    }
    return null;
  }

  Usuario agregarUsuario({
    required String nombreCompleto,
    required String correo,
    required String escuelaProfesional,
    required String contrasena,
  }) {
    final clave = normalizarCorreo(correo);
    final usuario = Usuario(
      id: '${_siguienteId++}',
      nombreCompleto: nombreCompleto.trim(),
      correo: clave,
      escuelaProfesional: escuelaProfesional.trim(),
    );
    _usuarios[clave] = usuario;
    _contrasenas[clave] = contrasena;
    return usuario;
  }

  Usuario actualizarUsuario({
    required String id,
    required String nombreCompleto,
    required String escuelaProfesional,
  }) {
    final actual = buscarPorId(id);
    if (actual == null) {
      throw StateError('Usuario no encontrado');
    }
    final actualizado = actual.copyWith(
      nombreCompleto: nombreCompleto.trim(),
      escuelaProfesional: escuelaProfesional.trim(),
    );
    _usuarios[normalizarCorreo(actualizado.correo)] = actualizado;
    return actualizado;
  }

  List<Actividad> actividadesPendientes() {
    final pendientes =
        _actividades.where((actividad) => actividad.esPendiente).toList()
          ..sort((a, b) => a.fechaEntrega.compareTo(b.fechaEntrega));
    return List.unmodifiable(pendientes);
  }

  String generarToken(Usuario usuario) => 'mock-token-${usuario.id}';

  Usuario? usuarioDesdeToken(String token) {
    if (!token.startsWith('mock-token-')) {
      return null;
    }
    return buscarPorId(token.substring('mock-token-'.length));
  }

  List<Actividad> _crearActividades(DateTime referencia) {
    DateTime enDia(int dias, int hora, [int minuto = 0]) {
      final base = DateTime(
        referencia.year,
        referencia.month,
        referencia.day,
      ).add(Duration(days: dias));
      return DateTime(base.year, base.month, base.day, hora, minuto);
    }

    return [
      Actividad(
        id: 'a1',
        titulo: 'Resolver ejercicios de límites',
        curso: 'Cálculo Diferencial',
        tipo: TipoActividad.tarea,
        fechaEntrega: enDia(0, 23, 59),
        completada: false,
      ),
      Actividad(
        id: 'a2',
        titulo: 'Examen parcial de cinemática',
        curso: 'Física I',
        tipo: TipoActividad.evaluacion,
        fechaEntrega: enDia(1, 8),
        completada: false,
      ),
      Actividad(
        id: 'a3',
        titulo: 'Avance del trabajo grupal',
        curso: 'Estadística Aplicada',
        tipo: TipoActividad.actividad,
        fechaEntrega: enDia(2, 14),
        completada: false,
      ),
      Actividad(
        id: 'a4',
        titulo: 'Entrega del proyecto final',
        curso: 'Programación Web',
        tipo: TipoActividad.actividad,
        fechaEntrega: enDia(4, 18),
        completada: false,
      ),
      Actividad(
        id: 'a5',
        titulo: 'Informe de laboratorio',
        curso: 'Química General',
        tipo: TipoActividad.tarea,
        fechaEntrega: enDia(6, 10),
        completada: false,
      ),
      Actividad(
        id: 'a6',
        titulo: 'Evaluación de comprensión',
        curso: 'Inglés Técnico',
        tipo: TipoActividad.evaluacion,
        fechaEntrega: enDia(9, 16),
        completada: false,
      ),
    ];
  }

  static const List<String> _dias = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  String nombreDia(DateTime fecha) => _dias[fecha.weekday - 1];

  List<BloqueHorario> listarHorario({String? dia, bool hoy = false}) {
    final filtro = hoy ? nombreDia(DateTime.now()) : dia;
    final lista = _horario.where((b) => filtro == null || b.dia == filtro).toList()
      ..sort((a, b) {
        final c = _dias.indexOf(a.dia).compareTo(_dias.indexOf(b.dia));
        return c != 0 ? c : a.horaInicio.compareTo(b.horaInicio);
      });
    return List.unmodifiable(lista);
  }

  BloqueHorario crearBloque(BloqueHorario bloque) {
    final nuevo = BloqueHorario(
      id: _siguienteBloqueId++,
      curso: bloque.curso,
      aula: bloque.aula,
      docente: bloque.docente,
      dia: bloque.dia,
      horaInicio: bloque.horaInicio,
      horaFin: bloque.horaFin,
    );
    _horario.add(nuevo);
    return nuevo;
  }

  BloqueHorario actualizarBloque(BloqueHorario bloque) {
    final indice = _horario.indexWhere((b) => b.id == bloque.id);
    if (indice == -1) throw StateError('Bloque no encontrado');
    _horario[indice] = bloque;
    return bloque;
  }

  void eliminarBloque(int id) {
    _horario.removeWhere((b) => b.id == id);
  }

  ResumenInicio resumenInicio() {
    final ahora = DateTime.now();
    final hoyNombre = nombreDia(ahora);
    final pendientes = actividadesPendientes();
    final clases = listarHorario(dia: hoyNombre);
    return ResumenInicio(
      fecha: DateTime(ahora.year, ahora.month, ahora.day),
      clasesHoy: clases,
      actividadesPendientes: pendientes,
      actividadesVencidas: 0,
      recordatoriosSinLeer: 0,
      avisosRecientes: const [],
    );
  }

  List<BloqueHorario> _crearHorario() {
    final hoy = nombreDia(DateTime.now());
    return [
      BloqueHorario(id: 1, curso: 'Cálculo Diferencial', aula: 'A-201', docente: 'Dr. Mamani', dia: hoy, horaInicio: '08:00', horaFin: '10:00'),
      BloqueHorario(id: 2, curso: 'Programación Web', aula: 'Lab-3', docente: 'Ing. Flores', dia: hoy, horaInicio: '10:00', horaFin: '12:00'),
      const BloqueHorario(id: 3, curso: 'Física I', aula: 'B-101', docente: 'Msc. Quispe', dia: 'Lunes', horaInicio: '07:00', horaFin: '09:00'),
      const BloqueHorario(id: 4, curso: 'Estadística Aplicada', aula: 'A-105', docente: 'Dra. Condori', dia: 'Miércoles', horaInicio: '14:00', horaFin: '16:00'),
    ];
  }
}
