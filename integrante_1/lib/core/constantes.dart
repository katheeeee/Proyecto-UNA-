class Constantes {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );
  static const bool usarDatosMock = bool.fromEnvironment(
    'USAR_MOCK',
    defaultValue: false,
  );
  static const Duration retrasoMock = Duration(seconds: 1);
  static const int longitudMinimaContrasena = 8;
  static const String correoPrueba = 'ana@est.unap.edu.pe';
  static const String contrasenaPrueba = 'UnapDemo2026';
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  static const String rutaRegistro = '/auth/registro/';
  static const String rutaLogin = '/auth/login/';
  static const String rutaLoginGoogle = '/auth/google/';
  static const String rutaPerfil = '/auth/perfil/';
  static const String rutaLogout = '/auth/logout/';
  static const String rutaCambiarContrasena = '/auth/cambiar-contrasena/';
  static const String rutaActividades = '/actividades/';
  static const String rutaActividadesPendientes =
      '/actividades/?pendientes=true';
  static const String rutaInicio = '/inicio/';
  static const String rutaHorario = '/horario/';
  static const String rutaHorarioAnalizarFoto = '/horario/analizar-foto/';
  static const String rutaHorarioBloques = '/horario/bloques/';
  static const String rutaRecordatorios = '/recordatorios/';
  static const String rutaDispositivos = '/dispositivos/';

  static const String rutaServicios = '/servicios/';
  static const String rutaAvisos = '/avisos/';
  static const String rutaAdminUsuarios = '/admin/usuarios/';
  static const String rutaComedorMenu = '/comedor/menu/';
  static const String rutaComedorExtraviados = '/comedor/extraviados/';
  static const String rutaMedico = '/medico/';
  static const String rutaMedicoServicio = '/medico/servicio/';
  static const String rutaMedicoEspecialidades = '/medico/especialidades/';
  static const String rutaMedicoHorarios = '/medico/horarios/';
  static const String rutaServicioSocial = '/social/';
  static const String rutaSocialServicio = '/social/servicio/';
  static const String rutaSocialHorarios = '/social/horarios/';
  static const String rutaTransporteInterprovincial =
      '/transporte/interprovincial/';
}
