import 'package:flutter/foundation.dart';

import '../../features/recordatorios/repositorios/repositorio_recordatorios.dart';

class ServicioDispositivoPush {
  const ServicioDispositivoPush();

  Future<String?> _obtenerTokenFcm() async {
    return null;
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
    try {
      final token = await _obtenerTokenFcm();
      if (token == null || token.isEmpty) return;
      await repo.registrarDispositivo(token, plataforma: _plataforma());
    } catch (_) {}
  }

  Future<void> eliminar(RepositorioRecordatorios repo) async {
    try {
      final token = await _obtenerTokenFcm();
      if (token == null || token.isEmpty) return;
      await repo.eliminarDispositivo(token);
    } catch (_) {}
  }
}
