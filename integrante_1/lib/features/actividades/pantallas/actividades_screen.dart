import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/formato_fechas.dart';
import '../../../core/rutas.dart';
import '../../auth/modelos/actividad.dart';
import '../providers/actividades_provider.dart';

class ActividadesScreen extends StatefulWidget {
  const ActividadesScreen({super.key});

  @override
  State<ActividadesScreen> createState() => _ActividadesScreenState();
}

class _ActividadesScreenState extends State<ActividadesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ActividadesProvider>().cargar();
    });
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _eliminar(Actividad a) async {
    final id = int.tryParse(a.id);
    if (id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar actividad'),
        content: Text('¿Eliminar "${a.titulo}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final provider = context.read<ActividadesProvider>();
    final hecho = await provider.eliminar(id);
    _mensaje(hecho ? 'Actividad eliminada' : (provider.error ?? 'No se pudo eliminar'));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ActividadesProvider>();
    final items = provider.actividades;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Actividades'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: provider.cargando ? null : () => context.read<ActividadesProvider>().cargar(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(RutasApp.actividadNueva),
        tooltip: 'Agregar actividad',
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Pendientes')),
                ButtonSegment(value: false, label: Text('Todas')),
              ],
              selected: {provider.soloPendientes},
              onSelectionChanged: (v) => context.read<ActividadesProvider>().cambiarFiltro(v.first),
            ),
          ),
          Expanded(child: _contenido(provider, items)),
        ],
      ),
    );
  }

  Widget _contenido(ActividadesProvider provider, List<Actividad> items) {
    if (provider.cargando && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(provider.error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => context.read<ActividadesProvider>().cargar(),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (items.isEmpty) {
      return const Center(child: Text('No hay actividades.'));
    }
    return RefreshIndicator(
      onRefresh: () => context.read<ActividadesProvider>().cargar(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final a = items[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: Checkbox(
                value: a.completada,
                onChanged: (v) => context.read<ActividadesProvider>().cambiarCompletada(a, v ?? false),
              ),
              title: Text(a.titulo, style: TextStyle(decoration: a.completada ? TextDecoration.lineThrough : null)),
              subtitle: Text('${a.curso} · ${_etiqueta(a.tipo)}\n${FormatoFechas.fechaCorta(a.fechaEntrega)} ${FormatoFechas.hora(a.fechaEntrega)}'),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'editar') context.push(RutasApp.actividadEditar, extra: a);
                  if (v == 'eliminar') _eliminar(a);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'editar', child: Text('Editar')),
                  PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
                ],
              ),
              onTap: () => context.push(RutasApp.actividadEditar, extra: a),
            ),
          );
        },
      ),
    );
  }

  String _etiqueta(TipoActividad tipo) {
    switch (tipo) {
      case TipoActividad.evaluacion:
        return 'Evaluación';
      case TipoActividad.actividad:
        return 'Actividad';
      case TipoActividad.tarea:
        return 'Tarea';
    }
  }
}
