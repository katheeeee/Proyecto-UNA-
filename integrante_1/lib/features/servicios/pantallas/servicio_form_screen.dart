import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../modelos/servicio.dart';
import '../providers/servicios_provider.dart';

class ServicioFormScreen extends StatefulWidget {
  const ServicioFormScreen({super.key, this.servicio});
  final Servicio? servicio;
  @override
  State<ServicioFormScreen> createState() => _ServicioFormScreenState();
}

class _ServicioFormScreenState extends State<ServicioFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  late final TextEditingController _descripcion;
  late String _categoria;
  late bool _activo;
  bool get _edit => widget.servicio != null;

  @override
  void initState() {
    super.initState();
    final s = widget.servicio;
    _nombre = TextEditingController(text: s?.nombre ?? '');
    _descripcion = TextEditingController(text: s?.descripcion ?? '');
    _categoria = s?.categoria ?? 'comedor';
    _activo = s?.activo ?? true;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    final p = context.read<ServiciosProvider>();
    final ok = await p.guardar(
      id: widget.servicio?.id,
      nombre: _nombre.text,
      descripcion: _descripcion.text,
      categoria: _categoria,
      activo: _activo,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(p.error ?? 'Error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final guardando = context.watch<ServiciosProvider>().guardando;
    return Scaffold(
      appBar: AppBar(title: Text(_edit ? 'Editar servicio' : 'Nuevo servicio')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _nombre,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Ingresa el nombre'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _categoria,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: const [
                  DropdownMenuItem(
                    value: 'comedor',
                    child: Text('Comedor universitario'),
                  ),
                  DropdownMenuItem(
                    value: 'transporte',
                    child: Text('Transporte universitario'),
                  ),
                  DropdownMenuItem(
                    value: 'medico',
                    child: Text('Servicio médico'),
                  ),
                  DropdownMenuItem(
                    value: 'social',
                    child: Text('Servicio social'),
                  ),
                  DropdownMenuItem(
                    value: 'avisos',
                    child: Text('Avisos institucionales'),
                  ),
                ],
                onChanged: (v) => setState(() => _categoria = v ?? _categoria),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descripcion,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Descripción'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Ingresa la descripción'
                    : null,
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activo'),
                value: _activo,
                onChanged: (v) => setState(() => _activo = v),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: guardando ? null : _guardar,
                  child: guardando
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_edit ? 'Guardar' : 'Crear'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
