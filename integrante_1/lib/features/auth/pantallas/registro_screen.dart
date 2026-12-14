import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../../../core/validadores.dart';
import '../../../core/widgets/logo_una_plus.dart';
import '../../../core/widgets/onda_superior.dart';
import '../providers/auth_provider.dart';

class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _correoController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _contrasenaController = TextEditingController();
  final _confirmarController = TextEditingController();
  bool _ocultarContrasena = true;
  bool _ocultarConfirmacion = true;

  @override
  void dispose() {
    _nombreController.dispose();
    _correoController.dispose();
    _telefonoController.dispose();
    _contrasenaController.dispose();
    _confirmarController.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final auth = context.read<AuthProvider>();
    final exito = await auth.registrar(
      nombreCompleto: _nombreController.text,
      correo: _correoController.text,
      escuelaProfesional: 'No especificada',
      contrasena: _contrasenaController.text,
      telefono: _telefonoController.text.trim(),
    );
    if (!mounted || !exito) {
      if (mounted) {
        final mensaje = context.read<AuthProvider>().error;
        if (mensaje != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(mensaje)));
        }
      }
      return;
    }
    context.go(RutasApp.bienvenida);
  }

  Future<void> _enviarGoogle() async {
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final exito = await auth.iniciarSesionConGoogle();
    if (!mounted || !exito) {
      if (mounted) {
        final mensaje = context.read<AuthProvider>().error;
        if (mensaje != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(mensaje)));
        }
      }
      return;
    }
    context.go(RutasApp.bienvenida);
  }

  void _irALogin() {
    context.read<AuthProvider>().limpiarError();
    context.go(RutasApp.login);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: TemaApp.blanco,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        color: TemaApp.blanco,
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 10),
                        child: const Center(
                          child: LogoUnaPlus(
                            color: TemaApp.verdeOscuro,
                            tamanoIcono: 58,
                            tamanoTexto: 32,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ClipPath(
                          clipper: OndaSuperiorClipper(),
                          child: Container(
                            width: double.infinity,
                            color: TemaApp.verdePrincipal,
                            padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Registro',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          color: TemaApp.cremaLogo,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  const SizedBox(height: 20),
                                  TextFormField(
                                    controller: _nombreController,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Nombre completo',
                                      prefixIcon: Icon(Icons.person_outline),
                                    ),
                                    validator: (v) => Validadores.obligatorio(
                                      v,
                                      campo: 'tu nombre completo',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _correoController,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    decoration: const InputDecoration(
                                      labelText: 'Correo',
                                      prefixIcon: Icon(Icons.mail_outline),
                                    ),
                                    validator: Validadores.correo,
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _telefonoController,
                                    keyboardType: TextInputType.phone,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Teléfono',
                                      prefixIcon: Icon(Icons.phone_outlined),
                                      prefixText: '+51 ',
                                    ),
                                    validator: Validadores.telefono,
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _contrasenaController,
                                    obscureText: _ocultarContrasena,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [
                                      AutofillHints.newPassword,
                                    ],
                                    decoration: InputDecoration(
                                      labelText: 'Contraseña',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline,
                                      ),
                                      suffixIcon: IconButton(
                                        onPressed: () => setState(
                                          () => _ocultarContrasena =
                                              !_ocultarContrasena,
                                        ),
                                        icon: Icon(
                                          _ocultarContrasena
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                    validator: Validadores.contrasena,
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _confirmarController,
                                    obscureText: _ocultarConfirmacion,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _enviar(),
                                    decoration: InputDecoration(
                                      labelText: 'Confirmar contraseña',
                                      prefixIcon: const Icon(
                                        Icons.lock_reset_outlined,
                                      ),
                                      suffixIcon: IconButton(
                                        onPressed: () => setState(
                                          () => _ocultarConfirmacion =
                                              !_ocultarConfirmacion,
                                        ),
                                        icon: Icon(
                                          _ocultarConfirmacion
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                    validator: (v) =>
                                        Validadores.confirmarContrasena(
                                          v,
                                          _contrasenaController.text,
                                        ),
                                  ),
                                  if (auth.error != null) ...[
                                    const SizedBox(height: 14),
                                    _MensajeError(mensaje: auth.error!),
                                  ],
                                  const SizedBox(height: 20),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: auth.procesando
                                          ? null
                                          : _enviar,
                                      child: auth.procesando
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.4,
                                                color: TemaApp.crema,
                                              ),
                                            )
                                          : const Text('Continuar'),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: auth.procesando
                                          ? null
                                          : _enviarGoogle,
                                      icon: const Icon(Icons.login),
                                      label: const Text('Registrarse con Google'),
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: TemaApp.crema,
                                        foregroundColor: TemaApp.verdeOscuro,
                                        side: const BorderSide(color: TemaApp.crema),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Text(
                                        '¿Ya tienes cuenta?',
                                        style: TextStyle(
                                          color: TemaApp.cremaLogo,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      SizedBox(
                                        height: 38,
                                        child: OutlinedButton(
                                          onPressed: auth.procesando
                                              ? null
                                              : _irALogin,
                                          style: OutlinedButton.styleFrom(
                                            backgroundColor: TemaApp.crema,
                                            foregroundColor:
                                                TemaApp.verdeOscuro,
                                            side: const BorderSide(
                                              color: TemaApp.crema,
                                            ),
                                            minimumSize: const Size(0, 38),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 18,
                                            ),
                                          ),
                                          child: const Text('Inicia sesión'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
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
        color: const Color(0xFFFFECEC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFB83A3A), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              mensaje,
              style: const TextStyle(color: Color(0xFF8F1F1F), fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
