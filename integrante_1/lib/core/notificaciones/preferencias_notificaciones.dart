import 'package:shared_preferences/shared_preferences.dart';

class PreferenciasNotificaciones {
  static const String _kGeneral = 'notif_general';
  static const String _kActividades = 'notif_cat_actividades';
  static const String _kClases = 'notif_cat_clases';
  static const String _kTransporte = 'notif_cat_transporte';
  static const String _kComedor = 'notif_cat_comedor';
  static const String _kServicios = 'notif_cat_servicios';
  static const String _kCincoMinutos = 'notif_actividades_5min';

  Future<bool> general() async => _leer(_kGeneral, true);
  Future<bool> actividades() async => _leer(_kActividades, true);
  Future<bool> clases() async => _leer(_kClases, true);
  Future<bool> transporte() async => _leer(_kTransporte, true);
  Future<bool> comedor() async => _leer(_kComedor, true);
  Future<bool> servicios() async => _leer(_kServicios, true);
  Future<bool> cincoMinutosAntes() async => _leer(_kCincoMinutos, false);

  Future<void> setGeneral(bool v) => _guardar(_kGeneral, v);
  Future<void> setActividades(bool v) => _guardar(_kActividades, v);
  Future<void> setClases(bool v) => _guardar(_kClases, v);
  Future<void> setTransporte(bool v) => _guardar(_kTransporte, v);
  Future<void> setComedor(bool v) => _guardar(_kComedor, v);
  Future<void> setServicios(bool v) => _guardar(_kServicios, v);
  Future<void> setCincoMinutosAntes(bool v) => _guardar(_kCincoMinutos, v);

  Future<bool> categoriaActiva(String categoria) async {
    if (!await general()) return false;
    switch (categoria) {
      case 'actividad':
        return actividades();
      case 'clase':
        return clases();
      case 'transporte':
        return transporte();
      case 'comedor':
        return comedor();
      case 'servicio':
        return servicios();
      default:
        return true;
    }
  }

  Future<bool> _leer(String clave, bool defecto) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(clave) ?? defecto;
  }

  Future<void> _guardar(String clave, bool valor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(clave, valor);
  }
}
