import '../modelos/comedor.dart';

abstract class RepositorioComedor {
  Future<({Map<String, String> horarios, List<MenuComida> menus})>
  obtenerMenu();
  Future<List<ObjetoExtraviado>> listarExtraviados({
    bool resueltos = false,
    String? tipo,
  });
  Future<ObjetoExtraviado> reportar({
    required String tipo,
    required String titulo,
    required String descripcion,
    required String lugar,
  });
  Future<ObjetoExtraviado> marcarResuelto(int id);
  Future<void> guardarMenu({
    required String dia,
    required String comida,
    required List<String> platos,
  });
}
