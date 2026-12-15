import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/actividades/pantallas/actividad_form_screen.dart';
import '../features/actividades/pantallas/actividades_screen.dart';
import '../features/actividades/pantallas/nueva_actividad_sheet.dart';
import '../features/admin/pantallas/admin_usuarios_screen.dart';
import '../features/admin/pantallas/panel_gestion_screen.dart';
import '../features/auth/modelos/actividad.dart';
import '../features/auth/pantallas/bienvenida_screen.dart';
import '../features/auth/pantallas/carga_screen.dart';
import '../features/auth/pantallas/login_screen.dart';
import '../features/auth/pantallas/registro_screen.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/avisos/pantallas/avisos_screen.dart';
import '../features/comedor/pantallas/comedor_screen.dart';
import '../features/medico/pantallas/medico_screen.dart';
import '../features/servicio_social/pantallas/servicio_social_screen.dart';
import '../features/horario/modelos/bloque_horario.dart';
import '../features/horario/pantallas/clase_form_screen.dart';
import '../features/horario/pantallas/horario_config_screen.dart';
import '../features/horario/pantallas/horario_foto_screen.dart';
import '../features/horario/pantallas/horario_revision_screen.dart';
import '../features/horario/pantallas/horario_screen.dart';
import '../features/inicio/pantallas/inicio_screen.dart';
import '../features/perfil/pantallas/cambiar_contrasena_screen.dart';
import '../features/perfil/pantallas/editar_perfil_screen.dart';
import '../features/perfil/pantallas/perfil_screen.dart';
import '../features/recordatorios/pantallas/recordatorios_screen.dart';
import '../features/servicios/pantallas/servicios_screen.dart';
import '../features/inicio/providers/inicio_provider.dart';

import 'package:provider/provider.dart';

import '../features/transporte/pantallas/transporte_screen.dart';
import 'widgets/barra_navegacion_una.dart';

class RutasApp {
  static const String carga = '/';
  static const String login = '/login';
  static const String registro = '/registro';
  static const String bienvenida = '/bienvenida';
  static const String panel = '/panel';
  static const String inicio = '/inicio';
  static const String horario = '/horario';
  static const String horarioConfig = '/horario/configurar';
  static const String horarioFoto = '/horario/configurar/foto';
  static const String horarioRevision = '/horario/configurar/revision';
  static const String horarioNuevo = '/horario/nuevo';
  static const String horarioEditar = '/horario/editar';
  static const String actividades = '/actividades';
  static const String actividadNueva = '/actividades/nueva';
  static const String actividadEditar = '/actividades/editar';
  static const String recordatorios = '/recordatorios';
  static const String servicios = '/servicios';
  static const String transporte = '/transporte';
  static const String comedor = '/comedor';
  static const String medico = '/medico';
  static const String servicioSocial = '/social';
  static const String avisos = '/avisos';
  static const String adminUsuarios = '/admin/usuarios';
  static const String perfil = '/perfil';
  static const String editarPerfil = '/perfil/editar';
  static const String cambiarContrasena = '/perfil/cambiar-contrasena';
}

GoRouter crearRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: RutasApp.carga,
    refreshListenable: auth,
    redirect: (context, state) {
      final autenticado = auth.autenticado;
      final esGestor = auth.usuario?.esGestor ?? false;
      final ubicacion = state.matchedLocation;
      final enCarga = ubicacion == RutasApp.carga;
      final enAuth =
          ubicacion == RutasApp.login || ubicacion == RutasApp.registro;
      final enBienvenida = ubicacion == RutasApp.bienvenida;
      final esRutaEstudiante = ubicacion == RutasApp.inicio ||
          ubicacion.startsWith(RutasApp.horario) ||
          ubicacion.startsWith(RutasApp.actividades) ||
          ubicacion == RutasApp.recordatorios;

      if (enCarga) {
        return null;
      }
      if (!autenticado) {
        if (enAuth) {
          return null;
        }
        return RutasApp.login;
      }
      if (auth.mostrarBienvenida) {
        if (enBienvenida) {
          return null;
        }
        return RutasApp.bienvenida;
      }
      final destino = esGestor ? RutasApp.panel : RutasApp.inicio;
      if (enAuth || enBienvenida) {
        return destino;
      }
      if (esGestor && esRutaEstudiante) {
        return RutasApp.panel;
      }
      if (!esGestor && ubicacion == RutasApp.panel) {
        return RutasApp.inicio;
      }
      if (ubicacion == RutasApp.adminUsuarios && !(auth.usuario?.esSuperadmin ?? false)) {
        return destino;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: RutasApp.carga,
        builder: (context, state) => const CargaScreen(),
      ),
      GoRoute(
        path: RutasApp.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RutasApp.registro,
        builder: (context, state) => const RegistroScreen(),
      ),
      GoRoute(
        path: RutasApp.bienvenida,
        builder: (context, state) => const BienvenidaScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          return _ShellNavegacion(
            ubicacion: state.matchedLocation,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: RutasApp.inicio,
            builder: (context, state) => const InicioScreen(),
          ),
          GoRoute(
            path: RutasApp.horario,
            builder: (context, state) => const HorarioScreen(),
          ),
          GoRoute(
            path: RutasApp.actividades,
            builder: (context, state) => const ActividadesScreen(),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) {
          return _ShellGestion(
            ubicacion: state.matchedLocation,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: RutasApp.panel,
            builder: (context, state) => const PanelGestionScreen(),
          ),
          GoRoute(
            path: RutasApp.perfil,
            builder: (context, state) => const PerfilScreen(),
          ),
        ],
      ),
      GoRoute(
        path: RutasApp.editarPerfil,
        builder: (context, state) => const EditarPerfilScreen(),
      ),
      GoRoute(
        path: RutasApp.cambiarContrasena,
        builder: (context, state) => const CambiarContrasenaScreen(),
      ),
      GoRoute(
        path: RutasApp.horarioConfig,
        builder: (context, state) => const HorarioConfigScreen(),
      ),
      GoRoute(
        path: RutasApp.horarioFoto,
        builder: (context, state) => const HorarioFotoScreen(),
      ),
      GoRoute(
        path: RutasApp.horarioRevision,
        builder: (context, state) => const HorarioRevisionScreen(),
      ),
      GoRoute(
        path: RutasApp.horarioNuevo,
        builder: (context, state) => const ClaseFormScreen(),
      ),
      GoRoute(
        path: RutasApp.horarioEditar,
        builder: (context, state) =>
            ClaseFormScreen(bloque: state.extra as BloqueHorario?),
      ),
      GoRoute(
        path: RutasApp.actividadNueva,
        builder: (context, state) => const ActividadFormScreen(),
      ),
      GoRoute(
        path: RutasApp.actividadEditar,
        builder: (context, state) =>
            ActividadFormScreen(actividad: state.extra as Actividad?),
      ),
      GoRoute(
        path: RutasApp.recordatorios,
        builder: (context, state) => const RecordatoriosScreen(),
      ),
      GoRoute(
        path: RutasApp.servicios,
        builder: (context, state) => const ServiciosScreen(),
      ),
      GoRoute(
        path: RutasApp.transporte,
        builder: (context, state) => const TransporteScreen(),
      ),
      GoRoute(
        path: RutasApp.comedor,
        builder: (context, state) => const ComedorScreen(),
      ),

      GoRoute(
        path: RutasApp.medico,
        builder: (context, state) => const MedicoScreen(),
      ),

      GoRoute(
        path: RutasApp.servicioSocial,
        builder: (context, state) => const ServicioSocialScreen(),
      ),
      GoRoute(
        path: RutasApp.avisos,
        builder: (context, state) =>
            AvisosScreen(servicioInicial: state.extra as String?),
      ),
      GoRoute(
        path: RutasApp.adminUsuarios,
        builder: (context, state) => const AdminUsuariosScreen(),
      ),
    ],
  );
}

class _ShellNavegacion extends StatelessWidget {
  const _ShellNavegacion({required this.ubicacion, required this.child});

  final String ubicacion;
  final Widget child;

  int get _indice {
    if (ubicacion.startsWith(RutasApp.horario)) return 1;
    if (ubicacion.startsWith(RutasApp.actividades)) return 2;
    if (ubicacion.startsWith(RutasApp.perfil)) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: child,
      bottomNavigationBar: BarraNavegacionUna(
        indiceActual: _indice,
        onSeleccion: (nuevoIndice) {
          final destino = switch (nuevoIndice) {
            1 => RutasApp.horario,
            2 => RutasApp.actividades,
            3 => RutasApp.perfil,
            _ => RutasApp.inicio,
          };
          context.go(destino);
        },
        onCentro: () => mostrarFormularioNuevaActividad(
          context,
          fechaInicial: context.read<InicioProvider>().fechaSeleccionada,
        ),
      ),
    );
  }
}

class _ShellGestion extends StatelessWidget {
  const _ShellGestion({required this.ubicacion, required this.child});

  final String ubicacion;
  final Widget child;

  int get _indice => ubicacion.startsWith(RutasApp.perfil) ? 1 : 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) {
          context.go(i == 1 ? RutasApp.perfil : RutasApp.panel);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Panel',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
