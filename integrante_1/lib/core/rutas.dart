import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/pantallas/login_screen.dart';
import '../features/auth/pantallas/registro_screen.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/horario/modelos/bloque_horario.dart';
import '../features/horario/pantallas/clase_form_screen.dart';
import '../features/horario/pantallas/horario_screen.dart';
import '../features/inicio/pantallas/inicio_screen.dart';
import '../features/perfil/pantallas/editar_perfil_screen.dart';
import '../features/perfil/pantallas/perfil_screen.dart';
import 'tema.dart';

class RutasApp {
  static const String login = '/login';
  static const String registro = '/registro';
  static const String inicio = '/inicio';
  static const String horario = '/horario';
  static const String horarioNuevo = '/horario/nuevo';
  static const String horarioEditar = '/horario/editar';
  static const String perfil = '/perfil';
  static const String editarPerfil = '/perfil/editar';
}

GoRouter crearRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: RutasApp.login,
    refreshListenable: auth,
    redirect: (context, state) {
      final autenticado = auth.autenticado;
      final ubicacion = state.matchedLocation;
      final enAutenticacion =
          ubicacion == RutasApp.login || ubicacion == RutasApp.registro;

      if (!autenticado && !enAutenticacion) {
        return RutasApp.login;
      }
      if (autenticado && enAutenticacion) {
        return RutasApp.inicio;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: RutasApp.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RutasApp.registro,
        builder: (context, state) => const RegistroScreen(),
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
        path: RutasApp.horarioNuevo,
        builder: (context, state) => const ClaseFormScreen(),
      ),
      GoRoute(
        path: RutasApp.horarioEditar,
        builder: (context, state) => ClaseFormScreen(bloque: state.extra as BloqueHorario?),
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
    if (ubicacion.startsWith(RutasApp.perfil)) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: TemaApp.bordeSuave)),
        ),
        child: NavigationBar(
          selectedIndex: _indice,
          onDestinationSelected: (nuevoIndice) {
            final destino = switch (nuevoIndice) {
              1 => RutasApp.horario,
              2 => RutasApp.perfil,
              _ => RutasApp.inicio,
            };
            context.go(destino);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Horario',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
