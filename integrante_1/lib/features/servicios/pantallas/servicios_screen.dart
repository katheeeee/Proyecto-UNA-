import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/servicios_provider.dart';
import 'servicio_form_screen.dart';

const _categorias = <String, String>{
  '': 'Todos',
  'comedor': 'Comedor',
  'transporte': 'Transporte',
  'medico': 'Médico',
  'social': 'Servicio social',
  'avisos': 'Avisos',
};

class ServiciosScreen extends StatefulWidget {
  const ServiciosScreen({super.key});
  @override
  State<ServiciosScreen> createState() => _ServiciosScreenState();
}

class _ServiciosScreenState extends State<ServiciosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ServiciosProvider>().cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServiciosProvider>();
    final esAdmin =
        context.watch<AuthProvider>().usuario?.puedeGestionar('servicios') ??
        false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Servicios universitarios'),
        actions: [
          IconButton(
            onPressed: provider.cargando
                ? null
                : () => context.read<ServiciosProvider>().cargar(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: esAdmin
          ? FloatingActionButton(
              onPressed: () async {
                final p = context.read<ServiciosProvider>();
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const ServicioFormScreen()),
                );
                if (ok == true && mounted) p.cargar();
              },
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: provider.categoria,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: _categorias.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: (v) =>
                      context.read<ServiciosProvider>().setCategoria(v ?? ''),
                ),
                if (esAdmin)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Ver inactivos (admin)'),
                    value: provider.todos,
                    onChanged: (v) =>
                        context.read<ServiciosProvider>().setTodos(v),
                  ),
              ],
            ),
          ),
          Expanded(child: _body(provider, esAdmin)),
        ],
      ),
    );
  }

  Widget _body(ServiciosProvider provider, bool esAdmin) {
    if (provider.cargando && provider.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(provider.error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.read<ServiciosProvider>().cargar(),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }
    if (provider.items.isEmpty) {
      return const Center(child: Text('No hay servicios disponibles.'));
    }
    return RefreshIndicator(
      onRefresh: () => context.read<ServiciosProvider>().cargar(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        itemCount: provider.items.length,
        itemBuilder: (context, i) {
          final s = provider.items[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: Icon(
                _icono(s.categoria),
                color: TemaApp.azulInstitucional,
              ),
              title: Text(s.nombre),
              subtitle: Text(
                '${_categorias[s.categoria] ?? s.categoria}${s.activo ? '' : ' · INACTIVO'}\n${s.descripcion}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: true,
              trailing: esAdmin
                  ? IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () async {
                        final p = context.read<ServiciosProvider>();
                        final ok = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ServicioFormScreen(servicio: s),
                          ),
                        );
                        if (ok == true && mounted) p.cargar();
                      },
                    )
                  : null,
              onTap: () {
                if (s.categoria == 'transporte') {
                  context.push(RutasApp.transporte);
                  return;
                }
                if (s.categoria == 'comedor') {
                  context.push(RutasApp.comedor);
                  return;
                }
                if (s.categoria == 'medico') {
                  context.push(RutasApp.medico);
                  return;
                }
                if (s.categoria == 'social') {
                  context.push(RutasApp.servicioSocial);
                  return;
                }
                context.push(RutasApp.avisos, extra: s.nombre);
              },
            ),
          );
        },
      ),
    );
  }

  IconData _icono(String c) {
    switch (c) {
      case 'comedor':
        return Icons.restaurant_outlined;
      case 'transporte':
        return Icons.directions_bus_outlined;
      case 'medico':
        return Icons.local_hospital_outlined;
      case 'social':
        return Icons.volunteer_activism_outlined;
      default:
        return Icons.campaign_outlined;
    }
  }
}
