import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/tema.dart';
import '../../auth/providers/auth_provider.dart';
import '../modelos/usuario_admin.dart';
import '../providers/admin_usuarios_provider.dart';

class AdminUsuariosScreen extends StatefulWidget {
  const AdminUsuariosScreen({super.key});
  @override
  State<AdminUsuariosScreen> createState() => _AdminUsuariosScreenState();
}

class _AdminUsuariosScreenState extends State<AdminUsuariosScreen> {
  final _q = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) context.read<AdminUsuariosProvider>().cargar(); });
  }
  @override
  void dispose() { _q.dispose(); super.dispose(); }

  void _msg(String t){ if(!mounted) return; ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(t))); }

  Future<void> _toggleActivo(UsuarioAdmin u) async {
    final miId = context.read<AuthProvider>().usuario?.id;
    if ('$miId' == '${u.id}' && u.activo) { _msg('No puedes desactivarte a ti mismo.'); return; }
    final p = context.read<AdminUsuariosProvider>();
    final ok = await p.actualizar(u.id, activo: !u.activo);
    if (!ok && mounted) _msg(p.error ?? 'No se pudo actualizar.');
  }

  Future<void> _toggleRol(UsuarioAdmin u) async {
    final miId = context.read<AuthProvider>().usuario?.id;
    final nuevo = u.esAdmin ? 'estudiante' : 'administrador';
    if ('$miId' == '${u.id}' && nuevo == 'estudiante') { _msg('No puedes quitarte el rol de administrador.'); return; }
    final p = context.read<AdminUsuariosProvider>();
    final ok = await p.actualizar(u.id, rol: nuevo);
    if (!ok && mounted) _msg(p.error ?? 'No se pudo actualizar.');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminUsuariosProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Administrar usuarios'), actions: [
        IconButton(onPressed: p.cargando?null:()=>context.read<AdminUsuariosProvider>().cargar(), icon: const Icon(Icons.refresh))
      ]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16,8,16,0), child: Column(children: [
          TextField(controller: _q, decoration: InputDecoration(labelText: 'Buscar por nombre o correo', prefixIcon: const Icon(Icons.search), suffixIcon: IconButton(icon: const Icon(Icons.clear), onPressed: (){ _q.clear(); context.read<AdminUsuariosProvider>().setQ(''); })), onSubmitted: (v)=>context.read<AdminUsuariosProvider>().setQ(v)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: DropdownButtonFormField<String>(initialValue: p.rol, decoration: const InputDecoration(labelText: 'Rol'), items: const [
              DropdownMenuItem(value:'', child: Text('Todos')), DropdownMenuItem(value:'estudiante', child: Text('Estudiante')), DropdownMenuItem(value:'administrador', child: Text('Administrador')),
            ], onChanged: (v)=>context.read<AdminUsuariosProvider>().setRol(v ?? ''))),
            const SizedBox(width: 12),
            Expanded(child: DropdownButtonFormField<String>(initialValue: p.activo, decoration: const InputDecoration(labelText: 'Estado'), items: const [
              DropdownMenuItem(value:'', child: Text('Todos')), DropdownMenuItem(value:'true', child: Text('Activos')), DropdownMenuItem(value:'false', child: Text('Inactivos')),
            ], onChanged: (v)=>context.read<AdminUsuariosProvider>().setActivo(v ?? ''))),
          ]),
        ])),
        const SizedBox(height: 8),
        Expanded(child: _body(p)),
      ]),
    );
  }

  Widget _body(AdminUsuariosProvider p) {
    if (p.cargando && p.items.isEmpty) return const Center(child: CircularProgressIndicator());
    if (p.error != null && p.items.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(p.error!, textAlign: TextAlign.center), const SizedBox(height:12), OutlinedButton(onPressed: ()=>context.read<AdminUsuariosProvider>().cargar(), child: const Text('Reintentar'))])));
    if (p.items.isEmpty) return const Center(child: Text('No hay usuarios.'));
    return RefreshIndicator(onRefresh: ()=>context.read<AdminUsuariosProvider>().cargar(), child: ListView.builder(
      padding: const EdgeInsets.fromLTRB(16,0,16,24), itemCount: p.items.length,
      itemBuilder: (context,i){ final u=p.items[i]; return Card(margin: const EdgeInsets.only(bottom:10), child: ListTile(
        leading: CircleAvatar(backgroundColor: TemaApp.azulClaro, child: Icon(u.esAdmin?Icons.admin_panel_settings:Icons.person, color: TemaApp.azulInstitucional)),
        title: Text(u.nombre.isEmpty?u.correo:u.nombre),
        subtitle: Text('${u.correo}\n${u.rol} · ${u.activo ? 'activo' : 'inactivo'}'),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(onSelected: (v){ if(v=='activo') _toggleActivo(u); if(v=='rol') _toggleRol(u); }, itemBuilder: (_)=>[
          PopupMenuItem(value:'activo', child: Text(u.activo?'Desactivar':'Activar')),
          PopupMenuItem(value:'rol', child: Text(u.esAdmin?'Hacer estudiante':'Hacer administrador')),
        ]),
      )); },
    ));
  }
}
