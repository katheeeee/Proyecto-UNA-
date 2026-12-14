import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../../../core/validadores.dart';
import '../../../core/widgets/logo_una_plus.dart';
import '../../../core/widgets/onda_superior.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _correoController = TextEditingController();
  final _contrasenaController = TextEditingController();
  bool _ocultarContrasena = true;
  bool _aceptaTerminos = false;
  bool _mostrarErrorTerminos = false;

  @override
  void dispose() {
    _correoController.dispose();
    _contrasenaController.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    FocusScope.of(context).unfocus();
    final valido = _formKey.currentState!.validate();
    final acepta = _aceptaTerminos;
    setState(() => _mostrarErrorTerminos = !acepta);
    if (!valido || !acepta) {
      return;
    }
    final auth = context.read<AuthProvider>();
    final exito = await auth.iniciarSesion(
      correo: _correoController.text,
      contrasena: _contrasenaController.text,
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

  void _irARegistro() {
    context.read<AuthProvider>().limpiarError();
    context.go(RutasApp.registro);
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
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
                        child: const Center(
                          child: LogoUnaPlus(
                            color: TemaApp.verdeOscuro,
                            tamanoIcono: 64,
                            tamanoTexto: 34,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ClipPath(
                          clipper: OndaSuperiorClipper(),
                          child: Container(
                            width: double.infinity,
                            color: TemaApp.verdePrincipal,
                            padding: const EdgeInsets.fromLTRB(24, 52, 24, 28),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Iniciar sesión',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          color: TemaApp.cremaLogo,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  const SizedBox(height: 22),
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
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _contrasenaController,
                                    obscureText: _ocultarContrasena,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    onFieldSubmitted: (_) => _enviar(),
                                    decoration: InputDecoration(
                                      labelText: 'Contraseña',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline,
                                      ),
                                      suffixIcon: IconButton(
                                        onPressed: () {
                                          setState(() {
                                            _ocultarContrasena =
                                                !_ocultarContrasena;
                                          });
                                        },
                                        icon: Icon(
                                          _ocultarContrasena
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                    validator: Validadores.contrasena,
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: () {
                                        ScaffoldMessenger.of(context)
                                          ..hideCurrentSnackBar()
                                          ..showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Función disponible próximamente.',
                                              ),
                                            ),
                                          );
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: TemaApp.cremaLogo,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                      ),
                                      child: const Text(
                                        '¿Olvidaste tu contraseña?',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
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
                                      label: const Text('Continuar con Google'),
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: TemaApp.crema,
                                        foregroundColor: TemaApp.verdeOscuro,
                                        side: const BorderSide(color: TemaApp.crema),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: Checkbox(
                                          value: _aceptaTerminos,
                                          onChanged: (v) {
                                            setState(() {
                                              _aceptaTerminos = v ?? false;
                                              _mostrarErrorTerminos = false;
                                            });
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () {
                                            setState(() {
                                              _aceptaTerminos =
                                                  !_aceptaTerminos;
                                              _mostrarErrorTerminos = false;
                                            });
                                          },
                                          child: const Text(
                                            'Acepto los Términos y Condiciones y la Política de Privacidad',
                                            style: TextStyle(
                                              color: TemaApp.cremaLogo,
                                              fontSize: 12.5,
                                              height: 1.35,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_mostrarErrorTerminos)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 6, left: 2),
                                      child: Text(
                                        'Debes aceptar los Términos y Condiciones para continuar',
                                        style: TextStyle(
                                          color: Color(0xFFFFD7D7),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  if (auth.error != null) ...[
                                    const SizedBox(height: 14),
                                    _MensajeError(mensaje: auth.error!),
                                  ],
                                  const Spacer(),
                                  const SizedBox(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Text(
                                        '¿Eres nuevo?',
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
                                              : _irARegistro,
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
                                          child: const Text('Regístrate'),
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
