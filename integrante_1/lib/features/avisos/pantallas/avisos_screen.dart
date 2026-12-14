import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formato_fechas.dart';
import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/notificaciones/preferencias_notificaciones.dart';
import '../../../core/tema.dart';
import '../../auth/providers/auth_provider.dart';
import '../modelos/aviso.dart';
import '../providers/avisos_provider.dart';
import '../servicios/recordatorio_evento_service.dart';
import 'aviso_form_screen.dart';

class AvisosScreen extends StatefulWidget {
  const AvisosScreen({super.key, this.servicioInicial});
  final String? servicioInicial;
  @override
  State<AvisosScreen> createState() => _AvisosScreenState();
}

class _AvisosScreenState extends State<AvisosScreen> {
  late final RecordatorioEventoService _recordatorios;
  final Set<int> _activos = {};
  bool _iniciado = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _iniciar());
  }

  Future<void> _iniciar() async {
    final notificaciones = context.read<NotificacionesService?>();
    final preferencias = context.read<PreferenciasNotificaciones?>();
    _recordatorios = RecordatorioEventoService(
      notificaciones: notificaciones,
      preferencias: preferencias,
    );
    final eventos = await _recordatorios.activos();
    if (!mounted) return;
    setState(() {
      _activos
        ..clear()
        ..addAll(eventos.keys);
      _iniciado = true;
    });
    final provider = context.read<AvisosProvider>();
    final servicio = widget.servicioInicial;
    if (servicio != null && servicio.isNotEmpty) {
      await provider.setServicio(servicio);
    } else {
      await provider.cargar();
    }
    await _sincronizar();
  }

  Future<void> _recargar() async {
    await context.read<AvisosProvider>().cargar();
    await _sincronizar();
  }

  Future<void> _sincronizar() async {
    if (!_iniciado) return;
    final provider = context.read<AvisosProvider>();
    await _recordatorios.sincronizar(provider.items);
    final eventos = await _recordatorios.activos();
    if (!mounted) return;
    setState(() {
      _activos
        ..clear()
        ..addAll(eventos.keys);
    });
  }

  Future<void> _alternarRecordatorio(Aviso aviso) async {
    if (aviso.fechaEvento == null) return;
    if (_activos.contains(aviso.id)) {
      await _recordatorios.desactivar(aviso.id);
      if (!mounted) return;
      setState(() => _activos.remove(aviso.id));
      _msg('Recordatorio eliminado.');
      return;
    }
    final notificaciones = context.read<NotificacionesService?>();
    if (notificaciones != null) {
      final permitidas = await notificaciones.notificacionesPermitidas();
      if (!permitidas) await notificaciones.solicitarPermiso();
    }
    final activado = await _recordatorios.activar(aviso);
    if (!mounted) return;
    if (!activado) {
      _msg('Este evento ya pasó.');
      return;
    }
    setState(() => _activos.add(aviso.id));
    final preferencias = context.read<PreferenciasNotificaciones?>();
    final habilitadas = preferencias == null
        ? true
        : await preferencias.categoriaActiva('servicio');
    if (!mounted) return;
    _msg(
      habilitadas
          ? 'Recordatorio activado para "${aviso.titulo}".'
          : 'Recordatorio guardado. Activa las notificaciones en Perfil para recibirlo.',
    );
  }

  void _msg(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _eliminar(Aviso a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar aviso'),
        content: Text('¿Eliminar "${a.titulo}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final provider = context.read<AvisosProvider>();
    final hecho = await provider.eliminar(a.id);
    if (hecho) {
      await _recordatorios.desactivar(a.id);
      if (mounted) setState(() => _activos.remove(a.id));
    }
    _msg(hecho ? 'Aviso eliminado' : (provider.error ?? 'No se pudo eliminar'));
  }

  Future<void> _editar(Aviso a) async {
    final provider = context.read<AvisosProvider>();
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AvisoFormScreen(aviso: a)),
    );
    if (ok == true && mounted) {
      await provider.cargar();
      await _sincronizar();
    }
  }

  Future<void> _crear() async {
    final provider = context.read<AvisosProvider>();
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AvisoFormScreen(
          servicioInicial: provider.servicio.isEmpty ? null : provider.servicio,
        ),
      ),
    );
    if (ok == true && mounted) {
      await provider.cargar();
      await _sincronizar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AvisosProvider>();
    final esAdmin =
        context.watch<AuthProvider>().usuario?.puedeGestionar('avisos') ??
        false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Avisos'),
        actions: [
          IconButton(
            onPressed: provider.cargando ? null : _recargar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: esAdmin
          ? FloatingActionButton(onPressed: _crear, child: const Icon(Icons.add))
          : null,
      body: Column(
        children: [
          if (provider.servicio.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Servicio: ${provider.servicio}',
                      style: const TextStyle(color: TemaApp.textoSecundario),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await context.read<AvisosProvider>().setServicio('');
                      await _sincronizar();
                    },
                    child: const Text('Ver todos'),
                  ),
                ],
              ),
            ),
          Expanded(child: _body(provider, esAdmin)),
        ],
      ),
    );
  }

  Widget _body(AvisosProvider provider, bool esAdmin) {
    if (provider.cargando && provider.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(provider.error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _recargar, child: const Text('Reintentar')),
            ],
          ),
        ),
      );
    }
    if (provider.items.isEmpty) {
      return const Center(child: Text('No hay avisos.'));
    }
    return RefreshIndicator(
      onRefresh: _recargar,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        itemCount: provider.items.length,
        itemBuilder: (context, i) {
          final a = provider.items[i];
          return _TarjetaAviso(
            aviso: a,
            esAdmin: esAdmin,
            recordatorioActivo: _activos.contains(a.id),
            onRecordatorio: () => _alternarRecordatorio(a),
            onEditar: () => _editar(a),
            onEliminar: () => _eliminar(a),
          );
        },
      ),
    );
  }
}

class _TarjetaAviso extends StatelessWidget {
  const _TarjetaAviso({
    required this.aviso,
    required this.esAdmin,
    required this.recordatorioActivo,
    required this.onRecordatorio,
    required this.onEditar,
    required this.onEliminar,
  });

  final Aviso aviso;
  final bool esAdmin;
  final bool recordatorioActivo;
  final VoidCallback onRecordatorio;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    final imagen = aviso.imagenUrl;
    final mostrarCampana = aviso.eventoVigente;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (imagen != null)
            Stack(
              children: [
                GestureDetector(
                  onTap: () => _verImagen(context, imagen),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.network(
                      imagen,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progreso) {
                        if (progreso == null) return child;
                        return Container(
                          color: TemaApp.menta.withValues(alpha: 0.35),
                          alignment: Alignment.center,
                          child: const CircularProgressIndicator(),
                        );
                      },
                      errorBuilder: (_, _, _) => Container(
                        color: TemaApp.menta.withValues(alpha: 0.35),
                        alignment: Alignment.center,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                ),
                if (mostrarCampana)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: _BotonRecordatorio(
                      activo: recordatorioActivo,
                      onTap: onRecordatorio,
                      sobreImagen: true,
                    ),
                  ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        aviso.titulo,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: TemaApp.verdeOscuro,
                        ),
                      ),
                    ),
                    if (mostrarCampana && imagen == null)
                      _BotonRecordatorio(
                        activo: recordatorioActivo,
                        onTap: onRecordatorio,
                      ),
                    if (esAdmin)
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'editar') onEditar();
                          if (v == 'eliminar') onEliminar();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'editar', child: Text('Editar')),
                          PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.campaign_outlined,
                      size: 15,
                      color: TemaApp.verdePrincipal,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        aviso.servicioNombre,
                        style: const TextStyle(
                          fontSize: 12,
                          color: TemaApp.textoSecundario,
                        ),
                      ),
                    ),
                  ],
                ),
                if (aviso.fechaEvento != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: TemaApp.menta.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.event_outlined,
                          size: 15,
                          color: TemaApp.verdeOscuro,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${FormatoFechas.fechaLarga(aviso.fechaEvento!)} · ${FormatoFechas.hora(aviso.fechaEvento!)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: TemaApp.verdeOscuro,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  aviso.mensaje,
                  style: const TextStyle(height: 1.4),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule,
                      size: 13,
                      color: TemaApp.textoSecundario,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Actualizado ${FormatoFechas.fechaCorta(aviso.fechaActualizacion)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: TemaApp.textoSecundario,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _verImagen(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Icon(Icons.broken_image_outlined, color: Colors.white),
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black45,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}

class _BotonRecordatorio extends StatelessWidget {
  const _BotonRecordatorio({
    required this.activo,
    required this.onTap,
    this.sobreImagen = false,
  });

  final bool activo;
  final VoidCallback onTap;
  final bool sobreImagen;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: activo ? 'Quitar recordatorio' : 'Recordarme este evento',
      child: Material(
        color: sobreImagen ? Colors.black45 : Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(
              activo
                  ? Icons.notifications_active
                  : Icons.notifications_none_outlined,
              size: 21,
              color: activo
                  ? const Color(0xFFFFC857)
                  : sobreImagen
                  ? Colors.white
                  : TemaApp.verdeOscuro,
            ),
          ),
        ),
      ),
    );
  }
}
