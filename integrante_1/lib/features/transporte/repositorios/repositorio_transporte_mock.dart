import '../../auth/datos/mock_db.dart';
import '../modelos/destino_interprovincial.dart';
import 'repositorio_transporte.dart';

class RepositorioTransporteMock implements RepositorioTransporte {
  RepositorioTransporteMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;
  List<DestinoInterprovincial>? _destinos;

  String get _contacto => _db.transporteInterprovincial().contacto;

  List<DestinoInterprovincial> get _lista {
    _destinos ??= List.of(_db.transporteInterprovincial().destinos);
    return _destinos!;
  }

  @override
  Future<RespuestaInterprovincial> obtenerInterprovincial({
    bool todos = false,
  }) async {
    final items = todos
        ? List<DestinoInterprovincial>.of(_lista)
        : _lista.where((d) => d.activo).toList();
    return RespuestaInterprovincial(contacto: _contacto, destinos: items);
  }

  @override
  Future<DestinoInterprovincial> crearDestino({
    required String provincia,
    String puntoSalida = '',
    String horarios = '',
    String descripcion = '',
    int orden = 0,
    bool activo = true,
  }) async {
    var siguiente = 1;
    for (final d in _lista) {
      final id = d.id ?? 0;
      if (id >= siguiente) siguiente = id + 1;
    }
    final nuevo = DestinoInterprovincial(
      id: siguiente,
      provincia: provincia,
      puntoSalida: puntoSalida,
      horarios: horarios,
      descripcion: descripcion,
      orden: orden,
      activo: activo,
    );
    _lista.add(nuevo);
    return nuevo;
  }

  @override
  Future<DestinoInterprovincial> actualizarDestino(
    int id, {
    String? provincia,
    String? puntoSalida,
    String? horarios,
    String? descripcion,
    int? orden,
    bool? activo,
  }) async {
    final indice = _lista.indexWhere((d) => d.id == id);
    final actual = _lista[indice];
    final nuevo = actual.copyWith(
      provincia: provincia,
      puntoSalida: puntoSalida,
      horarios: horarios,
      descripcion: descripcion,
      orden: orden,
      activo: activo,
    );
    _lista[indice] = nuevo;
    return nuevo;
  }

  @override
  Future<void> eliminarDestino(int id) async {
    _lista.removeWhere((d) => d.id == id);
  }
}
