import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../features/recordatorios/repositorios/repositorio_recordatorios.dart';
import 'notificaciones_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class ServicioDispositivoPush {
  ServicioDispositivoPush({this.notificaciones});

  final NotificacionesService? notificaciones;
  RepositorioRecordatorios? _repo;
  StreamSubscription<String>? _tokenSub;
  bool _inicializado = false;
  bool _disponible = false;

  bool get disponible => _disponible;

  Future<void> inicializar() async {
    if (_inicializado) return;
    _inicializado = true;
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    try {
      await Firebase.initializeApp();
      _disponible = true;
    } catch (_) {
      _disponible = false;
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    FirebaseMessaging.onMessage.listen((message) async {
      final titulo =
          message.notification?.title ??
          message.data['title']?.toString() ??
          'UNA+';
      final cuerpo =
          message.notification?.body ??
          message.data['body']?.toString() ??
          message.data['mensaje']?.toString() ??
          '';
      if (cuerpo.isEmpty) return;
      final notif = notificaciones;
      if (notif == null) return;
      try {
        await notif.mostrarAhora(
          id: DateTime.now().millisecondsSinceEpoch % 100000,
          titulo: titulo,
          cuerpo: cuerpo,
        );
      } catch (_) {}
    });

    _tokenSub = messaging.onTokenRefresh.listen((token) async {
      final repo = _repo;
      if (repo == null || token.isEmpty) return;
      try {
        await repo.registrarDispositivo(token, plataforma: _plataforma());
      } catch (_) {}
    });
  }

  Future<String?> _obtenerTokenFcm() async {
    if (!_disponible) return null;
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  String _plataforma() {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return 'web';
    }
  }

  Future<void> registrar(RepositorioRecordatorios repo) async {
    _repo = repo;
    if (!_disponible) return;
    try {
      final token = await _obtenerTokenFcm();
      if (token == null || token.isEmpty) return;
      await repo.registrarDispositivo(token, plataforma: _plataforma());
    } catch (_) {}
  }

  Future<void> eliminar(RepositorioRecordatorios repo) async {
    if (!_disponible) return;
    try {
      final token = await _obtenerTokenFcm();
      if (token == null || token.isEmpty) return;
      await repo.eliminarDispositivo(token);
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _tokenSub?.cancel();
  }
}
