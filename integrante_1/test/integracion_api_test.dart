import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:integrante_1/core/almacen_sesion.dart';
import 'package:integrante_1/features/actividades/repositorios/repositorio_actividades_mock.dart';
import 'package:integrante_1/features/admin/repositorios/repositorio_admin_usuarios_mock.dart';
import 'package:integrante_1/features/auth/datos/mock_db.dart';
import 'package:integrante_1/features/auth/providers/auth_provider.dart';
import 'package:integrante_1/features/auth/repositorios/repositorio_auth_mock.dart';
import 'package:integrante_1/features/avisos/repositorios/repositorio_avisos_mock.dart';
import 'package:integrante_1/features/comedor/repositorios/repositorio_comedor_mock.dart';
import 'package:integrante_1/features/medico/repositorios/repositorio_medico_mock.dart';
import 'package:integrante_1/features/servicio_social/repositorios/repositorio_servicio_social_mock.dart';
import 'package:integrante_1/features/transporte/repositorios/repositorio_transporte_mock.dart';
import 'package:integrante_1/features/horario/repositorios/repositorio_horario_mock.dart';
import 'package:integrante_1/features/inicio/repositorios/repositorio_inicio_mock.dart';
import 'package:integrante_1/features/recordatorios/repositorios/repositorio_recordatorios_mock.dart';
import 'package:integrante_1/features/servicios/repositorios/repositorio_servicios_mock.dart';
import 'package:integrante_1/main.dart';

class _AlmacenSesionMemoria extends AlmacenSesion {
  final Map<String, String> _datos = {};

  @override
  Future<String?> leerToken() async => _datos['token'];

  @override
  Future<void> guardarToken(String token) async => _datos['token'] = token;

  @override
  Future<void> eliminarToken() async => _datos.remove('token');
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('es_PE');
  });
  testWidgets('después del login navega a Inicio y muestra el resumen', (
    tester,
  ) async {
    await initializeDateFormatting('es');
    final almacen = _AlmacenSesionMemoria();
    final db = MockDb();
    final repositorio = RepositorioAuthMock(db: db, retraso: Duration.zero);
    final repoInicio = RepositorioInicioMock(db: db);
    final repoHorario = RepositorioHorarioMock(db: db);
    final repoActividades = RepositorioActividadesMock(db: db);
    final repoRecordatorios = RepositorioRecordatoriosMock(db: db);
    final repoServicios = RepositorioServiciosMock(db: db);
    final repoAvisos = RepositorioAvisosMock(db: db);
    final repoAdmin = RepositorioAdminUsuariosMock(db: db);
    final repoComedor = RepositorioComedorMock(db: db);
    final repoMedico = RepositorioMedicoMock(db: db);
    final repoSocial = RepositorioServicioSocialMock(db: db);
    final repoTransporte = RepositorioTransporteMock(db: db);
    final auth = AuthProvider(repositorio, almacen);
    await auth.init();

    await tester.pumpWidget(
      UNAPlusApp(
        almacen: almacen,
        auth: auth,
        repositorio: repositorio,
        repositorioInicio: repoInicio,
        repositorioHorario: repoHorario,
        repositorioActividades: repoActividades,
        repositorioRecordatorios: repoRecordatorios,
        repositorioServicios: repoServicios,
        repositorioAvisos: repoAvisos,
        repositorioAdmin: repoAdmin,
        repositorioComedor: repoComedor,
        repositorioMedico: repoMedico,
        repositorioSocial: repoSocial,
        repositorioTransporte: repoTransporte,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Iniciar sesión'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'ana@est.unap.edu.pe',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'UnapDemo2026');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('¡Bienvenido'), findsOneWidget);
    await tester.tap(find.text('Comenzar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Ana'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Servicios y avisos'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Servicios y avisos'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Ver horario'), -300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Ver horario'), findsOneWidget);
  });
}
