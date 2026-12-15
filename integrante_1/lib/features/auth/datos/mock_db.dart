import '../../admin/modelos/usuario_admin.dart';
import '../../avisos/modelos/aviso.dart';
import '../../horario/modelos/bloque_horario.dart';
import '../../inicio/modelos/resumen_inicio.dart';
import '../../recordatorios/modelos/recordatorio.dart';
import '../../servicios/modelos/servicio.dart';
import '../modelos/actividad.dart';
import '../modelos/usuario.dart';
import '../../comedor/modelos/comedor.dart';
import '../../medico/modelos/medico.dart';
import '../../servicio_social/modelos/servicio_social.dart';
import '../../transporte/modelos/destino_interprovincial.dart';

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
  final List<Recordatorio> _recordatorios = [];
  final List<ObjetoExtraviado> objetosExtraviados = [
    ObjetoExtraviado(
      id: 1,
      tipo: 'perdido',
      titulo: 'Casaca azul',
      descripcion: 'Talla M, con cierre.',
      lugar: 'Comedor central',
      resuelto: false,
      fechaReporte: DateTime(2026, 12, 8, 9),
      reportadoPor: 'Ana Quispe Mamani',
      esMio: true,
    ),
    ObjetoExtraviado(
      id: 2,
      tipo: 'encontrado',
      titulo: 'Tomatodo rojo',
      descripcion: '',
      lugar: 'Mesa 4',
      resuelto: false,
      fechaReporte: DateTime(2026, 12, 8, 10),
      reportadoPor: 'Luis Apaza',
      esMio: false,
    ),
  ];
  final List<Servicio> servicios = [
    const Servicio(
      id: 1,
      nombre: 'Comedor universitario',
      descripcion: 'Información del comedor universitario (menú y horarios).',
      categoria: 'comedor',
      activo: true,
    ),
    const Servicio(
      id: 2,
      nombre: 'Transporte universitario',
      descripcion:
          'Información del transporte universitario (rutas y horarios).',
      categoria: 'transporte',
      activo: true,
    ),
    const Servicio(
      id: 3,
      nombre: 'Servicio médico',
      descripcion: 'Información del servicio médico (horarios de atención).',
      categoria: 'medico',
      activo: true,
    ),
    const Servicio(
      id: 4,
      nombre: 'Servicio social',
      descripcion:
          'Información y orientación del Servicio Social universitario.',
      categoria: 'social',
      activo: true,
    ),
    const Servicio(
      id: 5,
      nombre: 'Eventos universitarios',
      descripcion: 'Eventos y actividades organizadas por la universidad.',
      categoria: 'avisos',
      activo: true,
    ),
  ];
  final List<Aviso> avisos = [];
  final List<UsuarioAdmin> usuariosAdmin = [
    UsuarioAdmin(
      id: 1,
      correo: 'ana@est.unap.edu.pe',
      nombre: 'Ana Quispe Mamani',
      rol: 'estudiante',
      activo: true,
      escuelaProfesional: 'Ingeniería de Sistemas',
      codigo: '',
      fechaRegistro: DateTime.now(),
    ),
    UsuarioAdmin(
      id: 2,
      correo: 'admin',
      nombre: 'Administrador',
      rol: 'administrador',
      activo: true,
      escuelaProfesional: '',
      codigo: '',
      fechaRegistro: DateTime.now(),
    ),
  ];
  int _siguienteId = 2;
  int _siguienteBloqueId = 100;
  int _siguienteActividadId = 100;
  int _siguienteServicioId = 100;
  int _siguienteAvisoId = 100;
  int _siguienteObjetoExtraviadoId = 100;

  int siguienteServicioId() => _siguienteServicioId++;
  int siguienteAvisoId() => _siguienteAvisoId++;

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

  void actualizarContrasena(String correo, String contrasena) {
    _contrasenas[normalizarCorreo(correo)] = contrasena;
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

  int _siguienteTokenRotado = 1;

  String generarToken(Usuario usuario) => 'mock-token-${usuario.id}';

  String rotarToken(Usuario usuario) =>
      'mock-token-${usuario.id}-rotado-${_siguienteTokenRotado++}';

  Usuario? usuarioDesdeToken(String token) {
    if (!token.startsWith('mock-token-')) {
      return null;
    }
    final id = token.substring('mock-token-'.length).split('-').first;
    return buscarPorId(id);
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

  List<Actividad> actividadesTodas() {
    final lista = List<Actividad>.from(_actividades)
      ..sort((a, b) => a.fechaEntrega.compareTo(b.fechaEntrega));
    return List.unmodifiable(lista);
  }

  Actividad crearActividad(Actividad actividad) {
    final nueva = Actividad(
      id: '${_siguienteActividadId++}',
      titulo: actividad.titulo,
      curso: actividad.curso,
      tipo: actividad.tipo,
      fechaEntrega: actividad.fechaEntrega,
      completada: actividad.completada,
      descripcion: actividad.descripcion,
    );
    _actividades.add(nueva);
    return nueva;
  }

  Actividad actualizarActividad(Actividad actividad) {
    final indice = _actividades.indexWhere((a) => a.id == actividad.id);
    if (indice == -1) throw StateError('Actividad no encontrada');
    _actividades[indice] = actividad;
    return actividad;
  }

  void eliminarActividad(String id) {
    _actividades.removeWhere((a) => a.id == id);
  }

  List<Recordatorio> listarRecordatorios({bool pendientes = false}) {
    final ahora = DateTime.now();
    final lista = _recordatorios.where((r) {
      if (!pendientes) return true;
      return !r.leido && !r.fechaHora.isAfter(ahora);
    }).toList()..sort((a, b) => b.fechaHora.compareTo(a.fechaHora));
    return List.unmodifiable(lista);
  }

  Recordatorio marcarRecordatorioLeido(int id) {
    final indice = _recordatorios.indexWhere((r) => r.id == id);
    if (indice == -1) throw StateError('Recordatorio no encontrado');
    final r = _recordatorios[indice];
    final actualizado = Recordatorio(
      id: r.id,
      actividadId: r.actividadId,
      actividadTitulo: r.actividadTitulo,
      mensaje: r.mensaje,
      fechaHora: r.fechaHora,
      leido: true,
      enviado: r.enviado,
    );
    _recordatorios[indice] = actualizado;
    return actualizado;
  }

  int marcarTodosRecordatoriosLeidos() {
    final ahora = DateTime.now();
    var n = 0;
    for (var i = 0; i < _recordatorios.length; i++) {
      final r = _recordatorios[i];
      if (!r.leido && !r.fechaHora.isAfter(ahora)) {
        _recordatorios[i] = Recordatorio(
          id: r.id,
          actividadId: r.actividadId,
          actividadTitulo: r.actividadTitulo,
          mensaje: r.mensaje,
          fechaHora: r.fechaHora,
          leido: true,
          enviado: r.enviado,
        );
        n++;
      }
    }
    return n;
  }

  List<BloqueHorario> listarHorario({String? dia, bool hoy = false}) {
    final filtro = hoy ? nombreDia(DateTime.now()) : dia;
    final lista =
        _horario.where((b) => filtro == null || b.dia == filtro).toList()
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

  List<BloqueHorario> reemplazarHorario(List<BloqueHorario> bloques) {
    _horario.clear();
    for (final b in bloques) {
      _horario.add(
        BloqueHorario(
          id: _siguienteBloqueId++,
          curso: b.curso,
          aula: b.aula,
          docente: b.docente,
          dia: b.dia,
          horaInicio: b.horaInicio,
          horaFin: b.horaFin,
        ),
      );
    }
    return listarHorario();
  }

  ResumenInicio resumenInicio() {
    final ahora = DateTime.now();
    final hoyNombre = nombreDia(ahora);
    final pendientes = actividadesPendientes();
    final clases = listarHorario(dia: hoyNombre);
    final sinLeer = _recordatorios
        .where((r) => !r.leido && !r.fechaHora.isAfter(ahora))
        .length;
    return ResumenInicio(
      fecha: DateTime(ahora.year, ahora.month, ahora.day),
      clasesHoy: clases,
      actividadesPendientes: pendientes,
      actividadesVencidas: 0,
      recordatoriosSinLeer: sinLeer,
      avisosRecientes: avisos
          .take(5)
          .map(
            (a) => AvisoResumen(
              id: a.id,
              titulo: a.titulo,
              mensaje: a.mensaje,
              servicio: a.servicioNombre,
            ),
          )
          .toList(),
    );
  }

  List<MenuComida> menusComedor() {
    return const [
      MenuComida(
        dia: 'Lunes',
        comida: 'desayuno',
        platos: ['Avena con leche', 'Pan con huevo', 'Fruta de estación'],
      ),
      MenuComida(
        dia: 'Lunes',
        comida: 'almuerzo',
        platos: ['Sopa de verduras', 'Arroz con pollo', 'Refresco de cebada'],
      ),
      MenuComida(
        dia: 'Martes',
        comida: 'desayuno',
        platos: ['Avena con leche', 'Pan con huevo', 'Fruta de estación'],
      ),
      MenuComida(
        dia: 'Martes',
        comida: 'almuerzo',
        platos: ['Crema de zapallo', 'Tallarín saltado', 'Mazamorra morada'],
      ),
      MenuComida(
        dia: 'Miércoles',
        comida: 'desayuno',
        platos: ['Avena con leche', 'Pan con huevo', 'Fruta de estación'],
      ),
      MenuComida(
        dia: 'Miércoles',
        comida: 'almuerzo',
        platos: [
          'Sopa de quinua',
          'Estofado de res con arroz',
          'Chicha morada',
        ],
      ),
      MenuComida(
        dia: 'Jueves',
        comida: 'desayuno',
        platos: ['Avena con leche', 'Pan con huevo', 'Fruta de estación'],
      ),
      MenuComida(
        dia: 'Jueves',
        comida: 'almuerzo',
        platos: ['Sopa de fideos', 'Ají de gallina', 'Gelatina'],
      ),
      MenuComida(
        dia: 'Viernes',
        comida: 'desayuno',
        platos: ['Avena con leche', 'Pan con huevo', 'Fruta de estación'],
      ),
      MenuComida(
        dia: 'Viernes',
        comida: 'almuerzo',
        platos: [
          'Caldo de gallina',
          'Pescado frito con ensalada',
          'Refresco de maracuyá',
        ],
      ),
    ];
  }

  ObjetoExtraviado reportarObjetoExtraviado({
    required String tipo,
    required String titulo,
    required String descripcion,
    required String lugar,
  }) {
    final objeto = ObjetoExtraviado(
      id: _siguienteObjetoExtraviadoId++,
      tipo: tipo,
      titulo: titulo,
      descripcion: descripcion,
      lugar: lugar,
      resuelto: false,
      fechaReporte: DateTime.now(),
      reportadoPor: usuarioPrueba.nombreCompleto,
      esMio: true,
    );
    objetosExtraviados.insert(0, objeto);
    return objeto;
  }

  ObjetoExtraviado marcarObjetoExtraviadoResuelto(int id) {
    final i = objetosExtraviados.indexWhere((o) => o.id == id);
    final actual = objetosExtraviados[i];
    final actualizado = ObjetoExtraviado(
      id: actual.id,
      tipo: actual.tipo,
      titulo: actual.titulo,
      descripcion: actual.descripcion,
      lugar: actual.lugar,
      resuelto: true,
      fechaReporte: actual.fechaReporte,
      reportadoPor: actual.reportadoPor,
      esMio: actual.esMio,
    );
    objetosExtraviados[i] = actualizado;
    return actualizado;
  }

  RespuestaMedico servicioMedico() {
    const servicio = ServicioMedicoInfo(
      nombre: 'Hospital Universitario (UNA Puno)',
      ubicacion:
          'Hospital Universitario, Universidad Nacional del Altiplano - Puno',
      latitud: null,
      longitud: null,
      correo: 'gvriquelme@unap.edu.pe',
      telefono: '973 112 046',
    );
    const horarios = <HorarioAtencionMedica>[
      HorarioAtencionMedica(
        diaSemana: 1,
        diaNombre: 'Lunes',
        horaInicio: '08:00:00',
        horaFin: '18:00:00',
      ),
      HorarioAtencionMedica(
        diaSemana: 2,
        diaNombre: 'Martes',
        horaInicio: '08:00:00',
        horaFin: '18:00:00',
      ),
      HorarioAtencionMedica(
        diaSemana: 3,
        diaNombre: 'Miércoles',
        horaInicio: '08:00:00',
        horaFin: '18:00:00',
      ),
      HorarioAtencionMedica(
        diaSemana: 4,
        diaNombre: 'Jueves',
        horaInicio: '08:00:00',
        horaFin: '18:00:00',
      ),
      HorarioAtencionMedica(
        diaSemana: 5,
        diaNombre: 'Viernes',
        horaInicio: '08:00:00',
        horaFin: '18:00:00',
      ),
    ];
    const especialidades = <EspecialidadMedica>[
      EspecialidadMedica(
        nombre: 'Medicina general',
        descripcion: 'Atención médica general.',
        icono: 'medical_services',
        orden: 1,
      ),
      EspecialidadMedica(
        nombre: 'Odontología',
        descripcion: 'Atención odontológica.',
        icono: 'dentistry',
        orden: 2,
      ),
      EspecialidadMedica(
        nombre: 'Psicología',
        descripcion: 'Atención psicológica.',
        icono: 'psychology',
        orden: 3,
      ),
      EspecialidadMedica(
        nombre: 'Tópico',
        descripcion: 'Atención de tópicos y primeros auxilios.',
        icono: 'healing',
        orden: 4,
      ),
      EspecialidadMedica(
        nombre: 'Laboratorio',
        descripcion: 'Análisis y exámenes de laboratorio.',
        icono: 'biotech',
        orden: 5,
      ),
      EspecialidadMedica(
        nombre: 'Farmacia',
        descripcion: 'Dispensación de medicamentos.',
        icono: 'local_pharmacy',
        orden: 6,
      ),
    ];
    return const RespuestaMedico(
      servicio: servicio,
      horarios: horarios,
      especialidades: especialidades,
    );
  }

  RespuestaInterprovincial transporteInterprovincial() {
    return const RespuestaInterprovincial(
      contacto: 'transporte@unap.edu.pe',
      destinos: [
        DestinoInterprovincial(
          id: 1,
          provincia: 'Melgar',
          puntoSalida: '',
          horarios: '',
          descripcion: 'Servicio gratuito para estudiantes.',
          orden: 1,
        ),
        DestinoInterprovincial(
          id: 2,
          provincia: 'Azángaro',
          puntoSalida: '',
          horarios: '',
          descripcion: 'Servicio gratuito para estudiantes.',
          orden: 2,
        ),
        DestinoInterprovincial(
          id: 3,
          provincia: 'Yunguyo',
          puntoSalida: '',
          horarios: '',
          descripcion: 'Servicio gratuito para estudiantes.',
          orden: 3,
        ),
        DestinoInterprovincial(
          id: 4,
          provincia: 'Huancané',
          puntoSalida: '',
          horarios: '',
          descripcion: 'Servicio gratuito para estudiantes.',
          orden: 4,
        ),
      ],
    );
  }

  RespuestaServicioSocial servicioSocial() {
    const servicio = ServicioSocialInfo(
      nombre: 'Sub Unidad de Servicio Social',
      descripcion: 'Responsable de promover el bienestar social de estudiantes, docentes y personal administrativo a través de programas de asesoría y orientación.',
      ubicacion: 'Estadio Monumental UNA Puno, Tribuna Sur, 2.º nivel',
      latitud: null,
      longitud: null,
      correo: 'serviciosocial@unap.edu.pe',
      telefono: '951 305 452',
    );
    const horarios = <HorarioAtencionSocialModel>[
      HorarioAtencionSocialModel(
        diaSemana: 1,
        diaNombre: 'Lunes',
        horaInicio: '07:30:00',
        horaFin: '14:30:00',
      ),
      HorarioAtencionSocialModel(
        diaSemana: 2,
        diaNombre: 'Martes',
        horaInicio: '07:30:00',
        horaFin: '14:30:00',
      ),
      HorarioAtencionSocialModel(
        diaSemana: 3,
        diaNombre: 'Miércoles',
        horaInicio: '07:30:00',
        horaFin: '14:30:00',
      ),
      HorarioAtencionSocialModel(
        diaSemana: 4,
        diaNombre: 'Jueves',
        horaInicio: '07:30:00',
        horaFin: '14:30:00',
      ),
      HorarioAtencionSocialModel(
        diaSemana: 5,
        diaNombre: 'Viernes',
        horaInicio: '07:30:00',
        horaFin: '14:30:00',
      ),
    ];
    return const RespuestaServicioSocial(
      servicio: servicio,
      horarios: horarios,
    );
  }

  List<BloqueHorario> _crearHorario() {
    final hoy = nombreDia(DateTime.now());
    return [
      BloqueHorario(
        id: 1,
        curso: 'Cálculo Diferencial',
        aula: 'A-201',
        docente: 'Dr. Mamani',
        dia: hoy,
        horaInicio: '08:00',
        horaFin: '10:00',
      ),
      BloqueHorario(
        id: 2,
        curso: 'Programación Web',
        aula: 'Lab-3',
        docente: 'Ing. Flores',
        dia: hoy,
        horaInicio: '10:00',
        horaFin: '12:00',
      ),
      const BloqueHorario(
        id: 3,
        curso: 'Física I',
        aula: 'B-101',
        docente: 'Msc. Quispe',
        dia: 'Lunes',
        horaInicio: '07:00',
        horaFin: '09:00',
      ),
      const BloqueHorario(
        id: 4,
        curso: 'Estadística Aplicada',
        aula: 'A-105',
        docente: 'Dra. Condori',
        dia: 'Miércoles',
        horaInicio: '14:00',
        horaFin: '16:00',
      ),
    ];
  }
}
