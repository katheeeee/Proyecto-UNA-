import '../../auth/datos/mock_db.dart';
import '../modelos/comedor.dart';
import 'repositorio_comedor.dart';

class RepositorioComedorMock implements RepositorioComedor {
  RepositorioComedorMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;

  @override
  Future<({Map<String, String> horarios, List<MenuComida> menus})>
  obtenerMenu() async {
    return (
      horarios: {'desayuno': '06:30-09:00', 'almuerzo': '11:30-14:00'},
      menus: _db.menusComedor(),
    );
  }

  @override
  Future<List<ObjetoExtraviado>> listarExtraviados({
    bool resueltos = false,
    String? tipo,
  }) async {
    var items = _db.objetosExtraviados.where((o) => resueltos || !o.resuelto);
    if (tipo != null && tipo.isNotEmpty) {
      items = items.where((o) => o.tipo == tipo);
    }
    return items.toList();
  }

  @override
  Future<ObjetoExtraviado> reportar({
    required String tipo,
    required String titulo,
    required String descripcion,
    required String lugar,
  }) async {
    return _db.reportarObjetoExtraviado(
      tipo: tipo,
      titulo: titulo,
      descripcion: descripcion,
      lugar: lugar,
    );
  }

  @override
  Future<ObjetoExtraviado> marcarResuelto(int id) async {
    return _db.marcarObjetoExtraviadoResuelto(id);
  }
}
