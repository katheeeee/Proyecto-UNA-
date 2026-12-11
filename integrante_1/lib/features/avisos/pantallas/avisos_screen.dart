import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formato_fechas.dart';
import '../../../core/tema.dart';
import '../../auth/providers/auth_provider.dart';
import '../modelos/aviso.dart';
import '../providers/avisos_provider.dart';
import 'aviso_form_screen.dart';

class AvisosScreen extends StatefulWidget {
  const AvisosScreen({super.key, this.servicioInicial});
  final String? servicioInicial;
  @override
  State<AvisosScreen> createState() => _AvisosScreenState();
}

class _AvisosScreenState extends State<AvisosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<AvisosProvider>();
      if (widget.servicioInicial != null && widget.servicioInicial!.isNotEmpty) {
        p.setServicio(widget.servicioInicial!);
      } else {
        p.cargar();
      }
    });
  }

  void _msg(String t) { if(!mounted) return; ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(t))); }

  Future<void> _eliminar(Aviso a) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx)=>AlertDialog(
      title: const Text('Eliminar aviso'), content: Text('¿Eliminar "${a.titulo}"?'),
      actions: [TextButton(onPressed: ()=>Navigator.pop(ctx,false), child: const Text('Cancelar')), TextButton(onPressed: ()=>Navigator.pop(ctx,true), child: const Text('Eliminar'))],
    ));
    if (ok!=true || !mounted) return;
    final p = context.read<AvisosProvider>();
    final hecho = await p.eliminar(a.id);
    _msg(hecho ? 'Aviso eliminado' : (p.error ?? 'No se pudo eliminar'));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AvisosProvider>();
    final esAdmin = context.watch<AuthProvider>().usuario?.rol == 'administrador';
    return Scaffold(
      appBar: AppBar(title: const Text('Avisos'), actions: [
        IconButton(onPressed: provider.cargando?null:()=>context.read<AvisosProvider>().cargar(), icon: const Icon(Icons.refresh))
      ]),
      floatingActionButton: esAdmin ? FloatingActionButton(onPressed: () async {
        final p = context.read<AvisosProvider>();
        final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_)=>AvisoFormScreen(servicioInicial: p.servicio.isEmpty?null:p.servicio)));
        if (ok==true && mounted) p.cargar();
      }, child: const Icon(Icons.add)) : null,
      body: Column(children: [
        if (provider.servicio.isNotEmpty)
          Padding(padding: const EdgeInsets.fromLTRB(16,8,16,0), child: Row(children: [
            Expanded(child: Text('Servicio: ${provider.servicio}', style: const TextStyle(color: TemaApp.textoSecundario))),
            TextButton(onPressed: ()=>context.read<AvisosProvider>().setServicio(''), child: const Text('Ver todos'))
          ])),
        Expanded(child: _body(provider, esAdmin)),
      ]),
    );
  }

  Widget _body(AvisosProvider provider, bool esAdmin) {
    if (provider.cargando && provider.items.isEmpty) return const Center(child: CircularProgressIndicator());
    if (provider.error != null && provider.items.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(provider.error!, textAlign: TextAlign.center), const SizedBox(height:12), OutlinedButton(onPressed: ()=>context.read<AvisosProvider>().cargar(), child: const Text('Reintentar'))])));
    if (provider.items.isEmpty) return const Center(child: Text('No hay avisos.'));
    return RefreshIndicator(
      onRefresh: ()=>context.read<AvisosProvider>().cargar(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16,8,16,88),
        itemCount: provider.items.length,
        itemBuilder: (context,i){
          final a = provider.items[i];
          return Card(margin: const EdgeInsets.only(bottom:10), child: ListTile(
            leading: const Icon(Icons.campaign_outlined, color: TemaApp.azulInstitucional),
            title: Text(a.titulo),
            subtitle: Text('${a.servicioNombre}\n${a.mensaje}\n${FormatoFechas.fechaCorta(a.fechaActualizacion)}'),
            isThreeLine: true,
            trailing: esAdmin ? PopupMenuButton<String>(onSelected: (v) async {
              if (v=='editar') { final p = context.read<AvisosProvider>(); final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_)=>AvisoFormScreen(aviso: a))); if (ok==true && mounted) p.cargar(); }
              if (v=='eliminar') _eliminar(a);
            }, itemBuilder: (_)=>const [PopupMenuItem(value:'editar', child: Text('Editar')), PopupMenuItem(value:'eliminar', child: Text('Eliminar'))]) : null,
          ));
        },
      ),
    );
  }
}
