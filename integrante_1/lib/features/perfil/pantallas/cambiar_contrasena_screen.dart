import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../../../core/validadores.dart';
import '../../auth/providers/auth_provider.dart';

class CambiarContrasenaScreen extends StatefulWidget {
  const CambiarContrasenaScreen({super.key});

  @override
  State<CambiarContrasenaScreen> createState() =>
      _CambiarContrasenaScreenState();
}

class _CambiarContrasenaScreenState extends State<CambiarContrasenaScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _actualController;
  late final TextEditingController _nuevaController;
  late final TextEditingController _confirmarController;
  bool _obscuro = true;

  @override
  void initState() {
    super.initState();
    _actualController = TextEditingController();
    _nuevaController = TextEditingController();
    _confirmarController = TextEditingController();
  }

  @override
  void dispose() {
    _actualController.dispose();
    _nuevaController.dispose();
    _confirmarController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final auth = context.read<AuthProvider>();
    final exito = await auth.cambiarContrasena(
      actual: _actualController.text,
      nueva: _nuevaController.text,
    );

    if (!mounted) {
      return;
    }

    if (!exito) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Contraseña actualizada correctamente.')),
      );
    context.go(RutasApp.perfil);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Cambiar contraseña')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Seguridad de la cuenta',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Ingresa tu contraseña actual y elige una nueva de al menos 8 caracteres.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: TemaApp.textoSecundario),
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _actualController,
                          obscureText: _obscuro,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Contraseña actual',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() => _obscuro = !_obscuro);
                              },
                              icon: Icon(
                                _obscuro
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              tooltip: _obscuro ? 'Mostrar' : 'Ocultar',
                            ),
                          ),
                          validator: (valor) => Validadores.obligatorio(
                            valor,
                            campo: 'tu contraseña actual',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _nuevaController,
                          obscureText: _obscuro,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Nueva contraseña',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          validator: Validadores.contrasena,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirmarController,
                          obscureText: _obscuro,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _guardar(),
                          decoration: const InputDecoration(
                            labelText: 'Confirmar nueva contraseña',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          validator: (valor) => Validadores.confirmarContrasena(
                            valor,
                            _nuevaController.text,
                          ),
                        ),
                        if (auth.error != null) ...[
                          const SizedBox(height: 14),
                          _MensajeError(mensaje: auth.error!),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: auth.procesando ? null : _guardar,
                          child: auth.procesando
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Actualizar contraseña'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: auth.procesando ? null : () => context.pop(),
                          child: const Text('Cancelar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MensajeError extends StatelessWidget {
  const _MensajeError({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            size: 20,
            color: Theme.of(context).colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              mensaje,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
