import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/notificaciones/preferencias_notificaciones.dart';
import '../../../core/tema.dart';

class NotificacionesPerfilScreen extends StatefulWidget {
  const NotificacionesPerfilScreen({super.key});

  @override
  State<NotificacionesPerfilScreen> createState() =>
      _NotificacionesPerfilScreenState();
}

class _NotificacionesPerfilScreenState
    extends State<NotificacionesPerfilScreen> {
  bool _cargando = true;
  bool _general = true;
  bool _actividades = true;
  bool _clases = true;
  bool _transporte = true;
  bool _comedor = true;
  bool _servicios = true;
  bool _cincoMinutos = false;
  bool _permisoNotificaciones = false;
  bool _permisoAlarmas = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final prefs = context.read<PreferenciasNotificaciones>();
    final notif = context.read<NotificacionesService?>();
    final valores = await Future.wait([
      prefs.general(),
      prefs.actividades(),
      prefs.clases(),
      prefs.transporte(),
      prefs.comedor(),
      prefs.servicios(),
      prefs.cincoMinutosAntes(),
    ]);
    final permisoNotif = await notif?.notificacionesPermitidas() ?? false;
    final permisoAlarmas = await notif?.alarmasExactasPermitidas() ?? false;
    if (!mounted) return;
    setState(() {
      _general = valores[0];
      _actividades = valores[1];
      _clases = valores[2];
      _transporte = valores[3];
      _comedor = valores[4];
      _servicios = valores[5];
      _cincoMinutos = valores[6];
      _permisoNotificaciones = permisoNotif;
      _permisoAlarmas = permisoAlarmas;
      _cargando = false;
    });
  }

  Future<void> _guardar(Future<void> Function(PreferenciasNotificaciones) fn) async {
    final prefs = context.read<PreferenciasNotificaciones>();
    await fn(prefs);
  }

  Future<void> _pedirPermisos() async {
    final notif = context.read<NotificacionesService?>();
    if (notif == null) return;
    final notifs = await notif.solicitarPermiso();
    final exactas = await notif.solicitarPermisoAlarmasExactas();
    final exactasEstado = await notif.alarmasExactasPermitidas();
    if (!mounted) return;
    setState(() {
      _permisoNotificaciones = notifs;
      _permisoAlarmas = exactas || exactasEstado;
    });
    final mensaje = _permisoAlarmas
        ? 'Permisos de notificación actualizados.'
        : 'Notificaciones activadas. Las alarmas exactas no se concedieron; se usarán avisos aproximados.';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notificaciones')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: _general,
                        title: const Text('Activar recordatorios'),
                        subtitle: const Text('Interruptor general'),
                        onChanged: (v) async {
                          setState(() => _general = v);
                          await _guardar((p) => p.setGeneral(v));
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Permisos',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        _estadoPermiso('Notificaciones', _permisoNotificaciones),
                        const SizedBox(height: 6),
                        _estadoPermiso('Alarmas exactas', _permisoAlarmas),
                        if (!_permisoAlarmas) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Si no se conceden alarmas exactas, los avisos se programan de forma aproximada.',
                            style: TextStyle(color: TemaApp.textoSecundario),
                          ),
                        ],
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _pedirPermisos,
                          icon: const Icon(Icons.notifications_active_outlined),
                          label: const Text('Revisar permisos'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      _switchCategoria('Actividades', 'Tareas, evaluaciones y entregas', _actividades, (v) async {
                        setState(() => _actividades = v);
                        await _guardar((p) => p.setActividades(v));
                      }),
                      const Divider(height: 1),
                      _switchCategoria('Clases', 'Recordatorios antes de clase', _clases, (v) async {
                        setState(() => _clases = v);
                        await _guardar((p) => p.setClases(v));
                      }),
                      const Divider(height: 1),
                      _switchCategoria('Transporte', 'Recordatorios de salida', _transporte, (v) async {
                        setState(() => _transporte = v);
                        await _guardar((p) => p.setTransporte(v));
                      }),
                      const Divider(height: 1),
                      _switchCategoria('Comedor', 'Avisos de turnos', _comedor, (v) async {
                        setState(() => _comedor = v);
                        await _guardar((p) => p.setComedor(v));
                      }),
                      const Divider(height: 1),
                      _switchCategoria('Servicios', 'Médico y servicio social', _servicios, (v) async {
                        setState(() => _servicios = v);
                        await _guardar((p) => p.setServicios(v));
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: SwitchListTile(
                    value: _cincoMinutos,
                    title: const Text('5 minutos antes (actividades)'),
                    subtitle: const Text('Opción adicional. Desactivada por defecto.'),
                    onChanged: (v) async {
                      setState(() => _cincoMinutos = v);
                      await _guardar((p) => p.setCincoMinutosAntes(v));
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _estadoPermiso(String nombre, bool activo) {
    final color = activo ? const Color(0xFF059669) : const Color(0xFFDC2626);
    return Row(
      children: [
        Icon(activo ? Icons.check_circle : Icons.error_outline, color: color, size: 18),
        const SizedBox(width: 8),
        Text(nombre),
        const Spacer(),
        Text(activo ? 'Concedido' : 'Pendiente', style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _switchCategoria(String titulo, String subtitulo, bool valor, Future<void> Function(bool) onChanged) {
    return SwitchListTile(
      value: valor,
      title: Text(titulo),
      subtitle: Text(subtitulo),
      onChanged: (v) => onChanged(v),
    );
  }
}
