import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class ResultadoProgramacion {
  const ResultadoProgramacion({
    required this.programada,
    required this.usaExactas,
  });

  final bool programada;
  final bool usaExactas;
}

class NotificacionesService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _inicializado = false;
  bool? _alarmasExactasPermitidas;

  bool get _soportado =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> inicializar() async {
    if (_inicializado || !_soportado) return;
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Lima'));
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: ios);
    await _plugin.initialize(settings: settings);
    _inicializado = true;
  }

  Future<bool> solicitarPermiso() async {
    if (!_soportado) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final permitido = await android?.requestNotificationsPermission();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final permitidoIos = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    return permitido ?? permitidoIos ?? false;
  }

  Future<bool> solicitarPermisoAlarmasExactas() async {
    if (!_soportado) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    final concedido = await android.requestExactAlarmsPermission();
    _alarmasExactasPermitidas = concedido ?? _alarmasExactasPermitidas;
    return _alarmasExactasPermitidas ?? false;
  }

  Future<bool> alarmasExactasPermitidas() async {
    if (!_soportado) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    final permitido = await android.canScheduleExactNotifications();
    _alarmasExactasPermitidas = permitido ?? false;
    return _alarmasExactasPermitidas ?? false;
  }

  Future<bool> notificacionesPermitidas() async {
    if (!_soportado) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    final enabled = await android.areNotificationsEnabled();
    return enabled ?? false;
  }

  Future<AndroidScheduleMode> _modo() async {
    final exactas = await alarmasExactasPermitidas();
    return exactas
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> activarRecordatorio({
    required int id,
    required String curso,
    required String aula,
    required String dia,
    required String horaInicio,
  }) async {
    if (!_inicializado) await inicializar();
    final partes = horaInicio.split(':');
    final hora = int.tryParse(partes[0]) ?? 0;
    final minuto = partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0;
    final diaSemana = _diaSemana(dia);
    if (diaSemana == null) return;

    final ahora = tz.TZDateTime.now(tz.local);
    var fecha = tz.TZDateTime(
      tz.local,
      ahora.year,
      ahora.month,
      ahora.day,
      hora,
      minuto,
    ).subtract(const Duration(minutes: 10));

    final diasRestantes = (diaSemana - ahora.weekday + 7) % 7;
    fecha = fecha.add(Duration(days: diasRestantes));
    if (!fecha.isAfter(ahora)) {
      fecha = fecha.add(const Duration(days: 7));
    }

    await _plugin.zonedSchedule(
      id: id,
      title: 'Recordatorio de clase',
      body: '$curso comienza en 10 minutos. Aula: $aula',
      scheduledDate: fecha,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'unaplus_recordatorios',
          'Recordatorios de clases',
          channelDescription: 'Avisos antes del inicio de tus clases',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: await _modo(),
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<bool> programarSemanal({
    required int id,
    required String titulo,
    required String cuerpo,
    required tz.TZDateTime fecha,
    required String canalId,
    required String canalNombre,
    required String canalDescripcion,
  }) async {
    if (!_soportado) return false;
    if (!_inicializado) await inicializar();
    await _plugin.zonedSchedule(
      id: id,
      title: titulo,
      body: cuerpo,
      scheduledDate: fecha,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          canalId,
          canalNombre,
          channelDescription: canalDescripcion,
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: await _modo(),
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
    return true;
  }

  Future<void> desactivarRecordatorio(int id) async {
    await cancelar(id);
  }

  Future<void> cancelar(int id) async {
    if (!_inicializado && _soportado) await inicializar();
    if (!_soportado) return;
    await _plugin.cancel(id: id);
  }

  Future<void> mostrarAhora({
    required int id,
    required String titulo,
    required String cuerpo,
    String canalId = 'unaplus_push',
    String canalNombre = 'Avisos UNA+',
    String canalDescripcion = 'Avisos y notificaciones de UNA+',
  }) async {
    if (!_soportado) return;
    if (!_inicializado) await inicializar();
    await _plugin.show(
      id: id,
      title: titulo,
      body: cuerpo,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          canalId,
          canalNombre,
          channelDescription: canalDescripcion,
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  }

  Future<bool> programarRecordatorioActividad({
    required int id,
    required String tituloActividad,
    required String curso,
    required DateTime fechaEntrega,
    required Duration anticipacion,
  }) async {
    return programarEn(
      id: id,
      titulo: 'Entrega próxima',
      cuerpo: '$tituloActividad · $curso',
      fecha: fechaEntrega.subtract(anticipacion),
      canalId: 'unaplus_actividades',
      canalNombre: 'Recordatorios de actividades',
      canalDescripcion: 'Avisos antes de la entrega de tus actividades',
    );
  }

  Future<bool> programarEn({
    required int id,
    required String titulo,
    required String cuerpo,
    required DateTime fecha,
    required String canalId,
    required String canalNombre,
    required String canalDescripcion,
  }) async {
    if (!_soportado) return false;
    if (!_inicializado) await inicializar();
    final programada = tz.TZDateTime.from(fecha, tz.local);
    if (!programada.isAfter(tz.TZDateTime.now(tz.local))) return false;
    await _plugin.zonedSchedule(
      id: id,
      title: titulo,
      body: cuerpo,
      scheduledDate: programada,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          canalId,
          canalNombre,
          channelDescription: canalDescripcion,
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: await _modo(),
    );
    return true;
  }

  int idRecordatorioActividad(String actividadId, int indice) {
    final base = actividadId.hashCode & 0x7fffffff;
    return 200000 + (base % 50000) * 10 + indice;
  }

  int? _diaSemana(String dia) {
    const mapa = {
      'Lunes': DateTime.monday,
      'Martes': DateTime.tuesday,
      'Miércoles': DateTime.wednesday,
      'Miercoles': DateTime.wednesday,
      'Jueves': DateTime.thursday,
      'Viernes': DateTime.friday,
      'Sábado': DateTime.saturday,
      'Sabado': DateTime.saturday,
      'Domingo': DateTime.sunday,
    };
    return mapa[dia];
  }
}
