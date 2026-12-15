import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../../../core/widgets/logo_una_plus.dart';
import '../../horario/providers/horario_provider.dart';
import '../providers/auth_provider.dart';

class BienvenidaScreen extends StatelessWidget {
  const BienvenidaScreen({super.key});

  Future<void> _comenzar(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final esGestor = auth.usuario?.esGestor ?? false;
    if (esGestor) {
      auth.consumirBienvenida();
      if (!context.mounted) return;
      context.go(RutasApp.panel);
      return;
    }
    final horario = context.read<HorarioProvider>();
    if (!horario.tieneHorario && !horario.cargando) {
      await horario.cargar();
    }
    if (!context.mounted) return;
    auth.consumirBienvenida();
    if (horario.error == null && !horario.tieneHorario) {
      context.go(RutasApp.horarioConfig);
    } else {
      context.go(RutasApp.inicio);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<AuthProvider>().usuario;
    final esGestor = usuario?.esGestor ?? false;
    final nombre = (usuario?.nombreCompleto ?? 'estudiante').trim();
    final primerNombre = nombre.isEmpty
        ? 'estudiante'
        : nombre.split(' ').first;
    return Scaffold(
      backgroundColor: TemaApp.blanco,
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: ClipPath(
              clipper: _DiagonalClipper(),
              child: Container(
                width: double.infinity,
                color: TemaApp.verdePrincipal,
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: ClipPath(
                        clipper: _DiagonalDerechaClipper(),
                        child: Container(
                          width: MediaQuery.of(context).size.width * 0.62,
                          color: TemaApp.verdeOscuro,
                        ),
                      ),
                    ),
                    SafeArea(
                      bottom: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: const LogoUnaPlus(
                            color: TemaApp.cremaLogo,
                            tamanoIcono: 72,
                            tamanoTexto: 40,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '¡Bienvenido, $primerNombre!',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: TemaApp.verdeOscuro,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      esGestor
                          ? 'Gestiona los servicios de UNA+ desde tu panel'
                          : 'Tu vida universitaria en un solo lugar',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: TemaApp.textoSecundario),
                    ),
                    const SizedBox(height: 22),
                    Expanded(
                      child: GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.35,
                        physics: const NeverScrollableScrollPhysics(),
                        children: esGestor
                            ? const [
                                _TarjetaFuncion(
                                  icono: Icons.campaign_outlined,
                                  titulo: 'Avisos y comunicados',
                                ),
                                _TarjetaFuncion(
                                  icono: Icons.restaurant_outlined,
                                  titulo: 'Comedor universitario',
                                ),
                                _TarjetaFuncion(
                                  icono: Icons.medical_services_outlined,
                                  titulo: 'Servicios de atención',
                                ),
                                _TarjetaFuncion(
                                  icono: Icons.admin_panel_settings_outlined,
                                  titulo: 'Gestión por rol',
                                ),
                              ]
                            : const [
                                _TarjetaFuncion(
                                  icono: Icons.calendar_month_outlined,
                                  titulo: 'Horario y tareas',
                                ),
                                _TarjetaFuncion(
                                  icono: Icons.directions_bus_outlined,
                                  titulo: 'Transporte universitario',
                                ),
                                _TarjetaFuncion(
                                  icono: Icons.medical_services_outlined,
                                  titulo: 'Servicio médico',
                                ),
                                _TarjetaFuncion(
                                  icono: Icons.volunteer_activism_outlined,
                                  titulo: 'Servicio social',
                                ),
                              ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => _comenzar(context),
                        child: const Text('Comenzar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaFuncion extends StatelessWidget {
  const _TarjetaFuncion({required this.icono, required this.titulo});
  final IconData icono;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TemaApp.menta.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TemaApp.bordeSuave),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icono, color: TemaApp.verdeOscuro, size: 30),
          const SizedBox(height: 8),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TemaApp.verdeOscuro,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _DiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height);
    path.lineTo(size.width, size.height - 58);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _DiagonalDerechaClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(size.width * 0.28, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
