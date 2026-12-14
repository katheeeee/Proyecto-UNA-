import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/tema.dart';
import '../modelos/usuario_admin.dart';
import '../providers/admin_usuarios_provider.dart';

class AdminUsuarioFormScreen extends StatefulWidget {
  const AdminUsuarioFormScreen({super.key});
  @override
  State<AdminUsuarioFormScreen> createState() =>
      _AdminUsuarioFormScreenState();
}

class _AdminUsuarioFormScreenState extends State<AdminUsuarioFormScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  String _rol = 'avisos';
  bool _verContrasena = false;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    final provider = context.read<AdminUsuariosProvider>();
    final ok = await provider.crear(
      nombre: _nombre.text.trim(),
      correo: _correo.text.trim().toLowerCase(),
      contrasena: _contrasena.text,
      rol: _rol,
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(provider.error ?? 'No se pudo crear.')),
        );
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final guardando = context.watch<AdminUsuariosProvider>().guardando;
    final roles = UsuarioAdmin.roles.entries
        .where((e) => e.key != 'estudiante')
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo encargado')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          children: [
            const Text(
              'Crea una cuenta para el encargado de un área. Solo podrá gestionar el módulo que le asignes.',
              style: TextStyle(color: TemaApp.textoSecundario, height: 1.4),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre completo',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Ingresa el nombre' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _correo,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Correo institucional',
                hintText: 'area@est.unap.edu.pe',
                prefixIcon: Icon(Icons.alternate_email),
              ),
              validator: (v) {
                final correo = (v ?? '').trim().toLowerCase();
                if (!correo.contains('@')) return 'Ingresa un correo válido';
                if (!correo.endsWith('@est.unap.edu.pe')) {
                  return 'Usa un correo @est.unap.edu.pe';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _rol,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Área asignada',
                prefixIcon: Icon(Icons.workspace_premium_outlined),
              ),
              items: [
                for (final e in roles)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _rol = v ?? 'avisos'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _contrasena,
              obscureText: !_verContrasena,
              decoration: InputDecoration(
                labelText: 'Contraseña',
                helperText: 'Mínimo 8 caracteres',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _verContrasena = !_verContrasena),
                  icon: Icon(
                    _verContrasena
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: (v) => (v == null || v.length < 8)
                  ? 'Usa al menos 8 caracteres'
                  : null,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: guardando ? null : _guardar,
              icon: guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(guardando ? 'Creando...' : 'Crear cuenta'),
            ),
          ],
        ),
      ),
    );
  }
}
