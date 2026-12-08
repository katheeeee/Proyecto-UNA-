import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../modelos/bloque_horario.dart';
import '../providers/horario_provider.dart';

class HorarioScreen extends StatefulWidget {
  const HorarioScreen({super.key, this.notificaciones});

  final NotificacionesService? notificaciones;

  @override
  State<HorarioScreen> createState() => _HorarioScreenState();
}

class _HorarioScreenState extends State<HorarioScreen> {
  late final NotificacionesService _notificaciones;

  @override
  void initState() {
    super.initState();
    _notificaciones = widget.notificaciones ?? NotificacionesService();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<HorarioProvider>().cargar();
    });
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _toggleRecordatorio(BloqueHorario bloque) async {
    final provider = context.read<HorarioProvider>();
    final activo = provider.recordatorioActivo(bloque.id);
    try {
      if (activo) {
        await _notificaciones.desactivarRecordatorio(bloque.id);
        provider.marcarRecordatorio(bloque.id, false);
        _mensaje('Recordatorio desactivado');
        return;
      }
      final permiso = await _notificaciones.solicitarPermiso();
      if (!permiso) {
        _mensaje('Debes permitir las notificaciones en tu dispositivo');
        return;
      }
      await _notificaciones.activarRecordatorio(
        id: bloque.id,
        curso: bloque.curso,
        aula: bloque.aula,
        dia: bloque.dia,
        horaInicio: bloque.horaInicio,
      );
      provider.marcarRecordatorio(bloque.id, true);
      _mensaje('Notificación programada para ${bloque.curso}');
    } catch (e) {
      _mensaje('No se pudo programar: $e');
    }
  }

  Future<void> _confirmarEliminar(BloqueHorario bloque) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar clase'),
        content: Text('¿Eliminar "${bloque.curso}" del horario?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    final ok = await context.read<HorarioProvider>().eliminar(bloque.id);
    if (!mounted) return;
    _mensaje(ok ? 'Clase eliminada' : (context.read<HorarioProvider>().error ?? 'No se pudo eliminar'));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HorarioProvider>();
    final bloques = provider.bloquesDelDia;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi horario'),
        actions: [
          IconButton(
            tooltip: 'Actualizar horario',
            icon: const Icon(Icons.refresh),
            onPressed: provider.cargando ? null : () => context.read<HorarioProvider>().cargar(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(RutasApp.horarioNuevo),
        tooltip: 'Agregar clase',
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Organiza tu semana académica',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: HorarioProvider.dias.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final dia = HorarioProvider.dias[index];
                final seleccionado = provider.diaSeleccionado == dia;
                return ChoiceChip(
                  label: Text(dia),
                  selected: seleccionado,
                  onSelected: (_) => context.read<HorarioProvider>().seleccionarDia(dia),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _contenido(provider, bloques)),
        ],
      ),
    );
  }

  Widget _contenido(HorarioProvider provider, List<BloqueHorario> bloques) {
    if (provider.cargando && provider.bloques.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.bloques.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 44, color: Colors.red),
              const SizedBox(height: 12),
              const Text('No se pudieron cargar los horarios',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(provider.error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => context.read<HorarioProvider>().cargar(),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (bloques.isEmpty) {
      return const Center(child: Text('No tienes clases programadas.'));
    }
    return RefreshIndicator(
      onRefresh: () => context.read<HorarioProvider>().cargar(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        itemCount: bloques.length,
        itemBuilder: (context, index) => _TarjetaClase(
          bloque: bloques[index],
          recordatorioActivo: provider.recordatorioActivo(bloques[index].id),
          onEditar: () => context.push(RutasApp.horarioEditar, extra: bloques[index]),
          onEliminar: () => _confirmarEliminar(bloques[index]),
          onRecordatorio: () => _toggleRecordatorio(bloques[index]),
        ),
      ),
    );
  }
}

class _TarjetaClase extends StatelessWidget {
  const _TarjetaClase({
    required this.bloque,
    required this.recordatorioActivo,
    required this.onEditar,
    required this.onEliminar,
    required this.onRecordatorio,
  });

  final BloqueHorario bloque;
  final bool recordatorioActivo;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;
  final VoidCallback onRecordatorio;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    bloque.curso,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Editar',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEditar,
                ),
                IconButton(
                  tooltip: 'Eliminar',
                  icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                  onPressed: onEliminar,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.access_time, color: TemaApp.azulInstitucional, size: 20),
                const SizedBox(width: 8),
                Text('${bloque.horaInicio} - ${bloque.horaFin}'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, color: TemaApp.azulInstitucional, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(bloque.aula.isEmpty ? 'Sin aula' : bloque.aula)),
              ],
            ),
            if (bloque.docente.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.person_outline, color: TemaApp.azulInstitucional, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(bloque.docente)),
                ],
              ),
            ],
            const Divider(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: Icon(recordatorioActivo ? Icons.notifications_active : Icons.notifications_none),
                label: Text(recordatorioActivo ? 'Desactivar recordatorio' : 'Activar recordatorio'),
                onPressed: onRecordatorio,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
