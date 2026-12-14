import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/notificaciones/preferencias_notificaciones.dart';
import '../modelos/aviso.dart';
import 'recordatorio_evento_store.dart';

class RecordatorioEventoService {
  RecordatorioEventoService({
    this.notificaciones,
    RecordatorioEventoStore? store,
    PreferenciasNotificaciones? preferencias,
    DateTime Function()? reloj,
  }) : _store = store ?? RecordatorioEventoStore(),
       _preferencias = preferencias ?? PreferenciasNotificaciones(),
       _reloj = reloj ?? DateTime.now;

  static const String canalId = 'unaplus_eventos';
  static const String canalNombre = 'Eventos universitarios';
  static const String canalDescripcion =
      'Avisos antes del inicio de los eventos de la universidad';

  final NotificacionesService? notificaciones;
  final RecordatorioEventoStore _store;
  final PreferenciasNotificaciones _preferencias;
  final DateTime Function() _reloj;

  Future<Map<int, DateTime>> activos() => _store.cargar();

  Future<bool> estaActivo(int avisoId) async {
    final eventos = await _store.cargar();
    return eventos.containsKey(avisoId);
  }

  Future<bool> activar(Aviso aviso) async {
    final fecha = aviso.fechaEvento;
    if (fecha == null || !fecha.isAfter(_reloj())) return false;
    final eventos = await _store.cargar();
    eventos[aviso.id] = fecha;
    await _store.guardar(eventos);
    if (await _preferencias.categoriaActiva('servicio')) {
      await _programar(aviso);
    }
    return true;
  }

  Future<void> desactivar(int avisoId) async {
    final eventos = await _store.cargar();
    if (eventos.remove(avisoId) != null) {
      await _store.guardar(eventos);
    }
    await _cancelar(avisoId);
  }

  Future<void> sincronizar(List<Aviso> avisos) async {
    final eventos = await _store.cargar();
    if (eventos.isEmpty) return;
    final porId = {for (final aviso in avisos) aviso.id: aviso};
    final activo = await _preferencias.categoriaActiva('servicio');
    var cambios = false;
    for (final id in eventos.keys.toList()) {
      final aviso = porId[id];
      final fecha = aviso?.fechaEvento;
      if (aviso == null || fecha == null || !fecha.isAfter(_reloj())) {
        eventos.remove(id);
        cambios = true;
        await _cancelar(id);
        continue;
      }
      if (eventos[id] != fecha) {
        eventos[id] = fecha;
        cambios = true;
      }
      if (activo) {
        await _programar(aviso);
      } else {
        await _cancelar(id);
      }
    }
    if (cambios) await _store.guardar(eventos);
  }

  Future<void> _programar(Aviso aviso) async {
    final servicio = notificaciones;
    final fecha = aviso.fechaEvento;
    if (servicio == null || fecha == null) return;
    final ahora = _reloj();
    var cuando = fecha.subtract(const Duration(hours: 1));
    if (!cuando.isAfter(ahora)) {
      cuando = fecha.subtract(const Duration(minutes: 5));
    }
    if (!cuando.isAfter(ahora)) return;
    await servicio.programarEn(
      id: _idNotificacion(aviso.id),
      titulo: 'Evento universitario',
      cuerpo: '${aviso.titulo} comienza pronto.',
      fecha: cuando,
      canalId: canalId,
      canalNombre: canalNombre,
      canalDescripcion: canalDescripcion,
    );
  }

  Future<void> _cancelar(int avisoId) async {
    final servicio = notificaciones;
    if (servicio == null) return;
    await servicio.cancelar(_idNotificacion(avisoId));
  }

  int _idNotificacion(int avisoId) => 400000 + (avisoId % 100000);
}
