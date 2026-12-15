import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../../../core/widgets/onda_superior.dart';
import '../../auth/providers/auth_provider.dart';

class PanelGestionScreen extends StatelessWidget {
  const PanelGestionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<AuthProvider>().usuario;
    final nombre = (usuario?.nombreCompleto ?? 'Administrador').trim();
    final primerNombre = nombre.isEmpty ? 'Administrador' : nombre.split(' ').first;
    final modulos = <_ModuloGestion>[
      if (usuario?.puedeGestionar('avisos') ?? false)
        const _ModuloGestion(
          titulo: 'Avisos',
          descripcion: 'Publica y edita comunicados',
          icono: Icons.campaign_outlined,
          ruta: RutasApp.avisos,
        ),
      if (usuario?.puedeGestionar('comedor') ?? false)
        const _ModuloGestion(
          titulo: 'Comedor',
          descripcion: 'Menú y objetos extraviados',
          icono: Icons.restaurant_outlined,
          ruta: RutasApp.comedor,
        ),
      if (usuario?.puedeGestionar('transporte') ?? false)
        const _ModuloGestion(
          titulo: 'Transporte',
          descripcion: 'Rutas y horarios interprovinciales',
          icono: Icons.directions_bus_outlined,
          ruta: RutasApp.transporte,
        ),
      if (usuario?.puedeGestionar('medico') ?? false)
        const _ModuloGestion(
          titulo: 'Servicio médico',
          descripcion: 'Especialidades y horarios de atención',
          icono: Icons.medical_services_outlined,
          ruta: RutasApp.medico,
        ),
      if (usuario?.puedeGestionar('social') ?? false)
        const _ModuloGestion(
          titulo: 'Servicio social',
          descripcion: 'Información y horarios de atención',
          icono: Icons.volunteer_activism_outlined,
          ruta: RutasApp.servicioSocial,
        ),
      if (usuario?.puedeGestionar('servicios') ?? false)
        const _ModuloGestion(
          titulo: 'Servicios',
          descripcion: 'Catálogo de servicios universitarios',
          icono: Icons.apps_outlined,
          ruta: RutasApp.servicios,
        ),
      if (usuario?.esSuperadmin ?? false)
        const _ModuloGestion(
          titulo: 'Usuarios',
          descripcion: 'Crear cuentas y asignar roles',
          icono: Icons.admin_panel_settings_outlined,
          ruta: RutasApp.adminUsuarios,
        ),
    ];

    return Scaffold(
      backgroundColor: TemaApp.fondo,
      body: Column(
        children: [
          ClipPath(
            clipper: OndaSuperiorClipper(),
            child: Container(
              width: double.infinity,
              color: TemaApp.verdePrincipal,
              padding: EdgeInsets.fromLTRB(
                24,
                MediaQuery.of(context).padding.top + 20,
                24,
                36,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hola, $primerNombre',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    usuario?.rolEtiqueta ?? 'Panel de gestión',
                    style: const TextStyle(
                      color: Color(0xFFDCEFED),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Gestiona la información que verán los estudiantes en UNA+.',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: modulos.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Tu cuenta no tiene módulos asignados. Contacta al superadministrador.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Tus módulos',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: TemaApp.verdeOscuro,
                          ),
                        ),
                      ),
                      for (final modulo in modulos) _TarjetaModulo(modulo: modulo),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _ModuloGestion {
  const _ModuloGestion({
    required this.titulo,
    required this.descripcion,
    required this.icono,
    required this.ruta,
  });

  final String titulo;
  final String descripcion;
  final IconData icono;
  final String ruta;
}

class _TarjetaModulo extends StatelessWidget {
  const _TarjetaModulo({required this.modulo});
  final _ModuloGestion modulo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push(modulo.ruta),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: TemaApp.menta.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(modulo.icono, color: TemaApp.verdeOscuro),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        modulo.titulo,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: TemaApp.verdeOscuro,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        modulo.descripcion,
                        style: const TextStyle(
                          fontSize: 13,
                          color: TemaApp.textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: TemaApp.textoSecundario),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
