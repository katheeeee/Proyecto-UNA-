import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificacionesService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _inicializado = false;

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
    if (kIsWeb) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final permitido = await android?.requestNotificationsPermission();
    return permitido ?? false;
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
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> desactivarRecordatorio(int id) async {
    if (!_inicializado) return;
    await _plugin.cancel(id: id);
  }

  Future<bool> programarRecordatorioActividad({
    required int id,
    required String tituloActividad,
    required String curso,
    required DateTime fechaEntrega,
    required Duration anticipacion,
  }) async {
    if (!_soportado) return false;
    if (!_inicializado) await inicializar();
    final programada = tz.TZDateTime.from(
      fechaEntrega,
      tz.local,
    ).subtract(anticipacion);
    if (!programada.isAfter(tz.TZDateTime.now(tz.local))) return false;
    await _plugin.zonedSchedule(
      id: id,
      title: 'Entrega próxima',
      body: '$tituloActividad · $curso',
      scheduledDate: programada,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'unaplus_actividades',
          'Recordatorios de actividades',
          channelDescription: 'Avisos antes de la entrega de tus actividades',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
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
