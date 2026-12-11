import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formato_fechas.dart';
import '../../../core/tema.dart';
import '../modelos/recordatorio.dart';
import '../providers/recordatorios_provider.dart';

class RecordatoriosScreen extends StatefulWidget {
  const RecordatoriosScreen({super.key});

  @override
  State<RecordatoriosScreen> createState() => _RecordatoriosScreenState();
}

class _RecordatoriosScreenState extends State<RecordatoriosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RecordatoriosProvider>().cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecordatoriosProvider>();
    final items = provider.recordatorios;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recordatorios'),
        actions: [
          TextButton(
            onPressed: provider.cargando ? null : () => context.read<RecordatoriosProvider>().marcarTodosLeidos(),
            child: const Text('Leer todos'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Pendientes')),
                ButtonSegment(value: false, label: Text('Todos')),
              ],
              selected: {provider.soloPendientes},
              onSelectionChanged: (v) => context.read<RecordatoriosProvider>().cambiarFiltro(v.first),
            ),
          ),
          Expanded(child: _contenido(provider, items)),
        ],
      ),
    );
  }

  Widget _contenido(RecordatoriosProvider provider, List<Recordatorio> items) {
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
                onPressed: () => context.read<RecordatoriosProvider>().cargar(),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (items.isEmpty) {
      return const Center(child: Text('No hay recordatorios.'));
    }
    return RefreshIndicator(
      onRefresh: () => context.read<RecordatoriosProvider>().cargar(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final r = items[i];
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              r.leido ? Icons.notifications_none : Icons.notifications_active,
              color: r.leido ? TemaApp.textoSecundario : TemaApp.azulInstitucional,
            ),
            title: Text(r.actividadTitulo.isEmpty ? 'Recordatorio' : r.actividadTitulo),
            subtitle: Text('${r.mensaje}\n${FormatoFechas.fechaCorta(r.fechaHora)} ${FormatoFechas.hora(r.fechaHora)}'),
            isThreeLine: true,
            trailing: r.leido
                ? null
                : TextButton(
                    onPressed: () => context.read<RecordatoriosProvider>().marcarLeido(r.id),
                    child: const Text('Leído'),
                  ),
          );
        },
      ),
    );
  }
}
