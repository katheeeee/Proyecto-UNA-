import '../../auth/datos/mock_db.dart';
import '../modelos/aviso.dart';
import '../modelos/imagen_aviso.dart';
import 'repositorio_avisos.dart';

class RepositorioAvisosMock implements RepositorioAvisos {
  RepositorioAvisosMock({MockDb? db}) : _db = db ?? MockDb();
  final MockDb _db;

  @override
  Future<List<Aviso>> listar({String? servicio}) async {
    var items = _db.avisos.toList();
    if (servicio != null && servicio.isNotEmpty) {
      items = items
          .where(
            (a) =>
                a.servicioNombre.toLowerCase() == servicio.toLowerCase() ||
                '${a.servicioId}' == servicio,
          )
          .toList();
    }
    items.sort((a, b) => b.fechaActualizacion.compareTo(a.fechaActualizacion));
    return items;
  }

  @override
  Future<Aviso> crear({
    required String titulo,
    required String mensaje,
    required String servicio,
    DateTime? fechaEvento,
    ImagenAviso? imagen,
  }) async {
    final sid = int.tryParse(servicio) ??
        _db.servicios
            .firstWhere(
              (s) => s.nombre.toLowerCase() == servicio.toLowerCase(),
              orElse: () => _db.servicios.first,
            )
            .id;
    final sn = _db.servicios
            .where((s) => s.id == sid)
            .map((s) => s.nombre)
            .firstOrNull ??
        servicio;
    final a = Aviso(
      id: _db.siguienteAvisoId(),
      titulo: titulo,
      mensaje: mensaje,
      servicioId: sid,
      servicioNombre: sn,
      fechaActualizacion: DateTime.now(),
      fechaEvento: fechaEvento,
    );
    _db.avisos.insert(0, a);
    return a;
  }

  @override
  Future<Aviso> actualizar(
    int id, {
    String? titulo,
    String? mensaje,
    String? servicio,
    DateTime? fechaEvento,
    bool actualizarFechaEvento = false,
    ImagenAviso? imagen,
    bool quitarImagen = false,
  }) async {
    final i = _db.avisos.indexWhere((a) => a.id == id);
    final cur = _db.avisos[i];
    final sid = servicio == null
        ? cur.servicioId
        : (int.tryParse(servicio) ?? cur.servicioId);
    final sn = _db.servicios
            .where((s) => s.id == sid)
            .map((s) => s.nombre)
            .firstOrNull ??
        cur.servicioNombre;
    final n = Aviso(
      id: id,
      titulo: titulo ?? cur.titulo,
      mensaje: mensaje ?? cur.mensaje,
      servicioId: sid,
      servicioNombre: sn,
      fechaActualizacion: DateTime.now(),
      imagenUrl: quitarImagen ? null : cur.imagenUrl,
      fechaEvento: actualizarFechaEvento ? fechaEvento : cur.fechaEvento,
    );
    _db.avisos[i] = n;
    return n;
  }

  @override
  Future<void> eliminar(int id) async {
    _db.avisos.removeWhere((a) => a.id == id);
  }
}
