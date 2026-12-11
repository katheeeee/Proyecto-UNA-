import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../modelos/aviso.dart';
import '../providers/avisos_provider.dart';

class AvisoFormScreen extends StatefulWidget {
  const AvisoFormScreen({super.key, this.aviso, this.servicioInicial});
  final Aviso? aviso;
  final String? servicioInicial;
  @override
  State<AvisoFormScreen> createState() => _AvisoFormScreenState();
}

class _AvisoFormScreenState extends State<AvisoFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _titulo;
  late final TextEditingController _mensaje;
  late final TextEditingController _servicio;
  bool get _edit => widget.aviso != null;

  @override
  void initState() {
    super.initState();
    final a = widget.aviso;
    _titulo = TextEditingController(text: a?.titulo ?? '');
    _mensaje = TextEditingController(text: a?.mensaje ?? '');
    _servicio = TextEditingController(text: a?.servicioNombre ?? widget.servicioInicial ?? '');
  }
  @override
  void dispose() { _titulo.dispose(); _mensaje.dispose(); _servicio.dispose(); super.dispose(); }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    final p = context.read<AvisosProvider>();
    final ok = await p.guardar(id: widget.aviso?.id, titulo: _titulo.text, mensaje: _mensaje.text, servicio: _servicio.text.trim());
    if (!mounted) return;
    if (ok) { Navigator.pop(context, true); }
    else { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(p.error ?? 'Error'))); }
  }

  @override
  Widget build(BuildContext context) {
    final guardando = context.watch<AvisosProvider>().guardando;
    return Scaffold(
      appBar: AppBar(title: Text(_edit ? 'Editar aviso' : 'Nuevo aviso')),
      body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Form(key: _form, child: Column(children: [
        TextFormField(controller: _titulo, decoration: const InputDecoration(labelText: 'Título'), validator: (v)=> (v==null||v.trim().isEmpty)?'Ingresa el título':null),
        const SizedBox(height: 12),
        TextFormField(controller: _servicio, decoration: const InputDecoration(labelText: 'Servicio (nombre o id)'), validator: (v)=> (v==null||v.trim().isEmpty)?'Ingresa el servicio':null),
        const SizedBox(height: 12),
        TextFormField(controller: _mensaje, maxLines: 4, decoration: const InputDecoration(labelText: 'Mensaje'), validator: (v)=> (v==null||v.trim().isEmpty)?'Ingresa el mensaje':null),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: guardando?null:_guardar, child: guardando? const SizedBox(width:22,height:22,child:CircularProgressIndicator(strokeWidth:2,color: Colors.white)) : Text(_edit?'Guardar':'Publicar'))),
      ]))),
    );
  }
}
