import '../modelos/recordatorio.dart';

abstract class RepositorioRecordatorios {
  Future<List<Recordatorio>> listar({bool pendientes = false});
  Future<Recordatorio> marcarLeido(int id);
  Future<int> marcarTodosLeidos();
  Future<void> registrarDispositivo(String token, {String plataforma = 'android'});
  Future<void> eliminarDispositivo(String token);
}
