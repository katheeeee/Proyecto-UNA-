import '../../auth/datos/mock_db.dart';
import '../modelos/servicio.dart';
import 'repositorio_servicios.dart';

class RepositorioServiciosMock implements RepositorioServicios {
  RepositorioServiciosMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;

  @override
  Future<List<Servicio>> listar({String? categoria, bool todos = false}) async {
    var items = _db.servicios.where((s) => todos || s.activo);
    if (categoria != null && categoria.isNotEmpty) items = items.where((s) => s.categoria == categoria);
    return items.toList();
  }

  @override
  Future<Servicio> obtener(int id) async => _db.servicios.firstWhere((s) => s.id == id);

  @override
  Future<Servicio> crear(Servicio servicio) async {
    final n = Servicio(id: _db.siguienteServicioId(), nombre: servicio.nombre, descripcion: servicio.descripcion, categoria: servicio.categoria, activo: servicio.activo);
    _db.servicios.add(n);
    return n;
  }

  @override
  Future<Servicio> actualizar(Servicio servicio) async {
    final i = _db.servicios.indexWhere((s) => s.id == servicio.id);
    if (i >= 0) _db.servicios[i] = servicio;
    return servicio;
  }
}
