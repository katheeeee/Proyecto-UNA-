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

  static const String rutaRegistro = '/auth/registro/';
  static const String rutaLogin = '/auth/login/';
  static const String rutaPerfil = '/auth/perfil/';
  static const String rutaLogout = '/auth/logout/';
  static const String rutaActividades = '/actividades/?pendientes=true';
  static const String rutaInicio = '/inicio/';
  static const String rutaHorario = '/horario/';
}
