import 'package:flutter/foundation.dart';

import '../modelos/destino_interprovincial.dart';
import '../repositorios/repositorio_transporte.dart';

class TransporteProvider extends ChangeNotifier {
  TransporteProvider(this._repo);
  final RepositorioTransporte _repo;

  RespuestaInterprovincial? _interprovincial;
  bool _cargando = false;
  String? _error;

  RespuestaInterprovincial? get interprovincial => _interprovincial;
  bool get cargando => _cargando;
  String? get error => _error;

  Future<void> cargarInterprovincial() async {
    if (_cargando) return;
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      _interprovincial = await _repo.obtenerInterprovincial();
    } catch (e) {
      _error = e.toString();
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }
}
