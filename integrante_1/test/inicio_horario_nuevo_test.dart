import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:go_router/go_router.dart';
import 'package:integrante_1/core/almacen_sesion.dart';
import 'package:integrante_1/core/tema.dart';
import 'package:integrante_1/features/actividades/providers/actividades_provider.dart';
import 'package:integrante_1/features/actividades/repositorios/repositorio_actividades_mock.dart';
import 'package:integrante_1/features/auth/datos/mock_db.dart';
import 'package:integrante_1/features/auth/providers/auth_provider.dart';
import 'package:integrante_1/features/auth/repositorios/repositorio_auth_mock.dart';
import 'package:integrante_1/features/horario/modelos/bloque_detectado.dart';
import 'package:integrante_1/features/horario/modelos/bloque_horario.dart';
import 'package:integrante_1/features/horario/providers/horario_provider.dart';
import 'package:integrante_1/features/horario/repositorios/repositorio_horario.dart';
import 'package:integrante_1/features/inicio/pantallas/inicio_screen.dart';
import 'package:integrante_1/features/inicio/providers/inicio_provider.dart';
import 'package:integrante_1/features/inicio/repositorios/repositorio_inicio_mock.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RepositorioHorarioFalso implements RepositorioHorario {
  RepositorioHorarioFalso(this._bloques);

  final List<BloqueHorario> _bloques;

  @override
  Future<List<BloqueHorario>> listar({String? dia, bool hoy = false}) async =>
      _bloques;

  @override
  Future<BloqueHorario> crear(BloqueHorario bloque) async => bloque;

  @override
  Future<BloqueHorario> actualizar(BloqueHorario bloque) async => bloque;

  @override
  Future<void> eliminar(int id) async {}

  @override
  Future<ResultadoAnalisisHorario> analizarFoto({
    required List<int> bytes,
    required String nombreArchivo,
    String? tipoContenido,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<List<BloqueHorario>> guardarBloques(
    List<BloqueDetectado> bloques,
  ) async => _bloques;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await initializeDateFormatting('es_PE');
  });

  late AuthProvider auth;
  late GoRouter router;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final db = MockDb();
    final repositorioAuth = RepositorioAuthMock(
      db: db,
      retraso: Duration.zero,
    );
    auth = AuthProvider(repositorioAuth, AlmacenSesion());
    await auth.iniciarSesion(
      correo: 'ana@est.unap.edu.pe',
      contrasena: 'UnapDemo2026',
    );
    router = GoRouter(
      initialLocation: '/inicio',
      routes: [
        GoRoute(
          path: '/inicio',
          builder: (context, state) => const InicioScreen(),
        ),
        GoRoute(
          path: '/horario/configurar',
          builder: (context, state) =>
              const Text('Pantalla de configuracion del horario'),
        ),
      ],
    );
  });

  Widget crearApp(List<BloqueHorario> bloques) {
    final db = MockDb();
    final inicio = InicioProvider(RepositorioInicioMock(db: db), auth);
    final horario = HorarioProvider(RepositorioHorarioFalso(bloques));
    final actividades = ActividadesProvider(RepositorioActividadesMock(db: db));
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<InicioProvider>.value(value: inicio),
        ChangeNotifierProvider<HorarioProvider>.value(value: horario),
        ChangeNotifierProvider<ActividadesProvider>.value(value: actividades),
      ],
      child: MaterialApp.router(theme: TemaApp.claro, routerConfig: router),
    );
  }

  testWidgets('muestra subir horario cuando el estudiante no tiene horario', (
    tester,
  ) async {
    await tester.pumpWidget(crearApp(const []));
    await tester.pumpAndSettle();

    expect(find.text('Configura tu horario'), findsOneWidget);
    expect(find.text('Subir horario'), findsOneWidget);

    await tester.tap(find.text('Subir horario'));
    await tester.pumpAndSettle();

    expect(find.text('Pantalla de configuracion del horario'), findsOneWidget);
  });

  testWidgets('oculta subir horario cuando el estudiante ya tiene horario', (
    tester,
  ) async {
    const bloques = [
      BloqueHorario(
        id: 1,
        curso: 'Cálculo',
        aula: 'A-1',
        docente: 'Docente',
        dia: 'Lunes',
        horaInicio: '08:00',
        horaFin: '10:00',
      ),
    ];
    await tester.pumpWidget(crearApp(bloques));
    await tester.pumpAndSettle();

    expect(find.text('Configura tu horario'), findsNothing);
    expect(find.text('Subir horario'), findsNothing);
  });
}
