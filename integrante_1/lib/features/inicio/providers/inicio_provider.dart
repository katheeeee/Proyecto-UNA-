import 'package:flutter/foundation.dart';

import '../../auth/providers/auth_provider.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/resumen_inicio.dart';
import '../repositorios/repositorio_inicio.dart';

class InicioProvider extends ChangeNotifier {
  InicioProvider(this._repositorio, this._auth);

  final RepositorioInicio _repositorio;
  final AuthProvider _auth;

  bool _cargando = false;
  String? _error;
  ResumenInicio? _resumen;
  DateTime _fechaSeleccionada = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  bool get cargando => _cargando;
  String? get error => _error;
  ResumenInicio? get resumen => _resumen;
  DateTime get fechaSeleccionada => _fechaSeleccionada;

  void seleccionarFecha(DateTime fecha) {
    _fechaSeleccionada = DateTime(fecha.year, fecha.month, fecha.day);
  }

  Future<void> cargar() async {
    if (_cargando || !_auth.autenticado) {
      return;
    }
    _cargando = true;
    _error = null;
    notifyListeners();

    try {
      _resumen = await _repositorio.obtenerResumen();
    } on ExcepcionAuth catch (excepcion) {
      _error = excepcion.mensaje;
      _resumen = null;
    } catch (_) {
      _error = 'No se pudo cargar el resumen. Inténtalo de nuevo.';
      _resumen = null;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  void limpiarError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }
}
