import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/tema.dart';
import '../modelos/comedor.dart';
import '../providers/comedor_provider.dart';

class ExtraviadosTab extends StatefulWidget {
  const ExtraviadosTab({super.key});

  @override
  State<ExtraviadosTab> createState() => _ExtraviadosTabState();
}

class _ExtraviadosTabState extends State<ExtraviadosTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ComedorProvider>().cargarObjetos();
    });
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _reportar() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _FormularioReporte(),
    );
    if (ok == true && mounted) _mensaje('Reporte publicado');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ComedorProvider>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _reportar,
        icon: const Icon(Icons.add),
        label: const Text('Reportar'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                for (final f in const {
                  '': 'Todos',
                  'perdido': 'Perdidos',
                  'encontrado': 'Encontrados',
                }.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.value),
                      selected: provider.filtroTipo == f.key,
                      onSelected: (_) =>
                          context.read<ComedorProvider>().setFiltroTipo(f.key),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: _contenido(provider)),
        ],
      ),
    );
  }

  Widget _contenido(ComedorProvider provider) {
    if (provider.cargandoObjetos && provider.objetos.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.errorObjetos != null && provider.objetos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(provider.errorObjetos!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () =>
                    context.read<ComedorProvider>().cargarObjetos(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    final visibles = provider.objetosFiltrados;
    if (visibles.isEmpty) {
      return const Center(child: Text('No hay objetos reportados.'));
    }
    return RefreshIndicator(
      onRefresh: () => context.read<ComedorProvider>().cargarObjetos(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
        itemCount: visibles.length,
        itemBuilder: (_, i) => _TarjetaObjeto(
          objeto: visibles[i],
          onResolver: () async {
            final ok = await context.read<ComedorProvider>().marcarResuelto(
              visibles[i].id,
            );
            if (!mounted) return;
            if (ok) {
              _mensaje(
                visibles[i].tipo == 'perdido'
                    ? 'Qué bueno que lo recuperaste'
                    : 'Marcado como entregado',
              );
            } else {
              _mensaje(
                context.read<ComedorProvider>().errorObjetos ??
                    'No se pudo actualizar.',
              );
            }
          },
        ),
      ),
    );
  }
}

class _TarjetaObjeto extends StatelessWidget {
  const _TarjetaObjeto({required this.objeto, required this.onResolver});

  final ObjetoExtraviado objeto;
  final VoidCallback onResolver;

  @override
  Widget build(BuildContext context) {
    final perdido = objeto.tipo == 'perdido';
    final color = perdido ? const Color(0xFFDC2626) : const Color(0xFF059669);
    final f = objeto.fechaReporte;
    final fecha = f == null
        ? ''
        : '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Chip(
                  label: Text(
                    perdido ? 'Perdido' : 'Encontrado',
                    style: TextStyle(color: color, fontSize: 12),
                  ),
                  backgroundColor: color.withValues(alpha: 0.1),
                  visualDensity: VisualDensity.compact,
                ),
                const Spacer(),
                Text(
                  fecha,
                  style: const TextStyle(color: TemaApp.textoSecundario),
                ),
              ],
            ),
            Text(
              objeto.titulo,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (objeto.descripcion.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(objeto.descripcion),
            ],
            const SizedBox(height: 6),
            if (objeto.lugar.isNotEmpty)
              _detalle(Icons.place_outlined, objeto.lugar),
            _detalle(Icons.person_outline, objeto.reportadoPor),
            if (objeto.esMio)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onResolver,
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(perdido ? 'Ya lo recuperé' : 'Ya lo entregué'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _detalle(IconData icono, String texto) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icono, size: 16, color: TemaApp.textoSecundario),
          const SizedBox(width: 6),
          Expanded(child: Text(texto)),
        ],
      ),
    );
  }
}

class _FormularioReporte extends StatefulWidget {
  const _FormularioReporte();

  @override
  State<_FormularioReporte> createState() => _FormularioReporteState();
}

class _FormularioReporteState extends State<_FormularioReporte> {
  final _formulario = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _descripcion = TextEditingController();
  final _lugar = TextEditingController();
  String _tipo = 'perdido';

  @override
  void dispose() {
    _titulo.dispose();
    _descripcion.dispose();
    _lugar.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formulario.currentState!.validate()) return;
    final provider = context.read<ComedorProvider>();
    final ok = await provider.reportar(
      tipo: _tipo,
      titulo: _titulo.text,
      descripcion: _descripcion.text,
      lugar: _lugar.text,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(provider.errorObjetos ?? 'No se pudo publicar.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final guardando = context.watch<ComedorProvider>().guardando;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formulario,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'perdido', label: Text('Perdí algo')),
                  ButtonSegment(
                    value: 'encontrado',
                    label: Text('Encontré algo'),
                  ),
                ],
                selected: {_tipo},
                onSelectionChanged: (s) => setState(() => _tipo = s.first),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titulo,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Objeto'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Escribe qué objeto es'
                    : null,
              ),
              TextFormField(
                controller: _descripcion,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Descripción (opcional)',
                ),
              ),
              TextFormField(
                controller: _lugar,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Lugar (opcional)',
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: guardando ? null : _enviar,
                  child: Text(guardando ? 'Publicando...' : 'Publicar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
