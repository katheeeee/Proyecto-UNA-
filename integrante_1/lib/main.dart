import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/almacen_sesion.dart';
import 'core/cliente_dio.dart';
import 'core/constantes.dart';
import 'core/notificaciones/notificaciones_service.dart';
import 'core/notificaciones/preferencias_notificaciones.dart';
import 'core/notificaciones/programador_recordatorios.dart';
import 'core/notificaciones/servicio_dispositivo_push.dart';
import 'core/rutas.dart';
import 'core/tema.dart';
import 'features/actividades/providers/actividades_provider.dart';
import 'features/actividades/repositorios/repositorio_actividades.dart';
import 'features/actividades/repositorios/repositorio_actividades_api.dart';
import 'features/actividades/repositorios/repositorio_actividades_mock.dart';
import 'features/admin/providers/admin_usuarios_provider.dart';
import 'features/admin/repositorios/repositorio_admin_usuarios.dart';
import 'features/admin/repositorios/repositorio_admin_usuarios_api.dart';
import 'features/admin/repositorios/repositorio_admin_usuarios_mock.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/avisos/providers/avisos_provider.dart';
import 'features/avisos/repositorios/repositorio_avisos.dart';
import 'features/avisos/repositorios/repositorio_avisos_api.dart';
import 'features/avisos/repositorios/repositorio_avisos_mock.dart';
import 'features/comedor/providers/comedor_provider.dart';
import 'features/comedor/repositorios/repositorio_comedor.dart';
import 'features/comedor/repositorios/repositorio_comedor_api.dart';
import 'features/comedor/repositorios/repositorio_comedor_mock.dart';
import 'features/comedor/servicios/recordatorio_comedor_service.dart';
import 'features/medico/providers/medico_provider.dart';
import 'features/medico/repositorios/repositorio_medico.dart';
import 'features/medico/repositorios/repositorio_medico_api.dart';
import 'features/medico/repositorios/repositorio_medico_mock.dart';
import 'features/medico/servicios/recordatorio_medico_service.dart';

import 'features/servicio_social/providers/servicio_social_provider.dart';
import 'features/servicio_social/repositorios/repositorio_servicio_social.dart';
import 'features/servicio_social/repositorios/repositorio_servicio_social_api.dart';
import 'features/servicio_social/repositorios/repositorio_servicio_social_mock.dart';

import 'features/transporte/providers/transporte_provider.dart';
import 'features/transporte/repositorios/repositorio_transporte.dart';
import 'features/transporte/repositorios/repositorio_transporte_api.dart';
import 'features/transporte/repositorios/repositorio_transporte_mock.dart';
import 'features/auth/repositorios/repositorio_auth.dart';
import 'features/auth/repositorios/repositorio_auth_api.dart';
import 'features/auth/repositorios/repositorio_auth_mock.dart';
import 'features/horario/providers/horario_provider.dart';
import 'features/horario/repositorios/repositorio_horario.dart';
import 'features/horario/repositorios/repositorio_horario_api.dart';
import 'features/horario/repositorios/repositorio_horario_mock.dart';
import 'features/horario/servicios/recordatorios_clase_service.dart';
import 'features/inicio/providers/inicio_provider.dart';
import 'features/inicio/repositorios/repositorio_inicio.dart';
import 'features/inicio/repositorios/repositorio_inicio_api.dart';
import 'features/inicio/repositorios/repositorio_inicio_mock.dart';
import 'features/perfil/providers/perfil_provider.dart';
import 'features/recordatorios/providers/recordatorios_provider.dart';
import 'features/recordatorios/repositorios/repositorio_recordatorios.dart';
import 'features/recordatorios/repositorios/repositorio_recordatorios_api.dart';
import 'features/recordatorios/repositorios/repositorio_recordatorios_mock.dart';
import 'features/servicios/providers/servicios_provider.dart';
import 'features/servicios/repositorios/repositorio_servicios.dart';
import 'features/servicios/repositorios/repositorio_servicios_api.dart';
import 'features/servicios/repositorios/repositorio_servicios_mock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');

  final notificaciones = NotificacionesService();
  await notificaciones.inicializar();
  final push = ServicioDispositivoPush(notificaciones: notificaciones);
  await push.inicializar();
  final recordatoriosClase = RecordatoriosClaseService(notificaciones);
  final preferenciasNotificaciones = PreferenciasNotificaciones();
  final programadorRecordatorios = ProgramadorRecordatorios(
    notificaciones: notificaciones,
    preferencias: preferenciasNotificaciones,
  );

  final almacen = AlmacenSesion();
  final cliente = ClienteDio(almacen);
  final RepositorioAuth repositorio = Constantes.usarDatosMock
      ? RepositorioAuthMock()
      : RepositorioAuthApi(cliente);
  final RepositorioInicio repoInicio = Constantes.usarDatosMock
      ? RepositorioInicioMock()
      : RepositorioInicioApi(cliente);
  final RepositorioHorario repoHorario = Constantes.usarDatosMock
      ? RepositorioHorarioMock()
      : RepositorioHorarioApi(cliente);
  final RepositorioActividades repoActividades = Constantes.usarDatosMock
      ? RepositorioActividadesMock()
      : RepositorioActividadesApi(cliente);
  final RepositorioRecordatorios repoRecordatorios = Constantes.usarDatosMock
      ? RepositorioRecordatoriosMock()
      : RepositorioRecordatoriosApi(cliente);

  final RepositorioServicios repoServicios = Constantes.usarDatosMock
      ? RepositorioServiciosMock()
      : RepositorioServiciosApi(cliente);
  final RepositorioAvisos repoAvisos = Constantes.usarDatosMock
      ? RepositorioAvisosMock()
      : RepositorioAvisosApi(cliente);
  final RepositorioAdminUsuarios repoAdmin = Constantes.usarDatosMock
      ? RepositorioAdminUsuariosMock()
      : RepositorioAdminUsuariosApi(cliente);
  final RepositorioComedor repoComedor = Constantes.usarDatosMock
      ? RepositorioComedorMock()
      : RepositorioComedorApi(cliente);

  final RepositorioMedico repoMedico = Constantes.usarDatosMock
      ? RepositorioMedicoMock()
      : RepositorioMedicoApi(cliente);

  final RepositorioServicioSocial repoSocial = Constantes.usarDatosMock
      ? RepositorioServicioSocialMock()
      : RepositorioServicioSocialApi(cliente);

  final RepositorioTransporte repoTransporte = Constantes.usarDatosMock
      ? RepositorioTransporteMock()
      : RepositorioTransporteApi(cliente);

  final auth = AuthProvider(repositorio, almacen);
  cliente.onTokenExpirado = auth.cerrarSesion;
  await auth.init();

  if (auth.autenticado) {
    await push.registrar(repoRecordatorios);
  }

  runApp(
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
      notificaciones: notificaciones,
      recordatoriosClase: recordatoriosClase,
      servicioPush: push,
      programadorRecordatorios: programadorRecordatorios,
      preferenciasNotificaciones: preferenciasNotificaciones,
    ),
  );
}

class UNAPlusApp extends StatefulWidget {
  const UNAPlusApp({
    super.key,
    required this.almacen,
    required this.auth,
    required this.repositorio,
    required this.repositorioInicio,
    required this.repositorioHorario,
    required this.repositorioActividades,
    required this.repositorioRecordatorios,
    required this.repositorioServicios,
    required this.repositorioAvisos,
    required this.repositorioAdmin,
    required this.repositorioComedor,
    required this.repositorioMedico,
    required this.repositorioSocial,
    required this.repositorioTransporte,
    this.notificaciones,
    this.recordatoriosClase,
    this.servicioPush,
    this.programadorRecordatorios,
    this.preferenciasNotificaciones,
  });

  final AlmacenSesion almacen;
  final AuthProvider auth;
  final RepositorioAuth repositorio;
  final RepositorioInicio repositorioInicio;
  final RepositorioHorario repositorioHorario;
  final RepositorioActividades repositorioActividades;
  final RepositorioRecordatorios repositorioRecordatorios;
  final RepositorioServicios repositorioServicios;
  final RepositorioAvisos repositorioAvisos;
  final RepositorioAdminUsuarios repositorioAdmin;
  final RepositorioComedor repositorioComedor;
  final RepositorioMedico repositorioMedico;
  final RepositorioServicioSocial repositorioSocial;
  final RepositorioTransporte repositorioTransporte;
  final NotificacionesService? notificaciones;
  final RecordatoriosClaseService? recordatoriosClase;
  final ServicioDispositivoPush? servicioPush;
  final ProgramadorRecordatorios? programadorRecordatorios;
  final PreferenciasNotificaciones? preferenciasNotificaciones;

  @override
  State<UNAPlusApp> createState() => _UNAPlusAppState();
}

class _UNAPlusAppState extends State<UNAPlusApp> {
  late final GoRouter _router;
  bool _autenticadoPrevio = false;

  @override
  void initState() {
    super.initState();
    _router = crearRouter(widget.auth);
    _autenticadoPrevio = widget.auth.autenticado;
    widget.auth.addListener(_onAuthCambio);
    if (_autenticadoPrevio) {
      _sincronizarRecordatorios();
    }
  }

  void _onAuthCambio() {
    final actual = widget.auth.autenticado;
    if (actual && !_autenticadoPrevio) {
      widget.servicioPush?.registrar(widget.repositorioRecordatorios);
      _sincronizarRecordatorios();
    } else if (!actual && _autenticadoPrevio) {
      widget.servicioPush?.eliminar(widget.repositorioRecordatorios);
    }
    _autenticadoPrevio = actual;
  }

  Future<void> _sincronizarRecordatorios() async {
    final programador = widget.programadorRecordatorios;
    final recordatoriosClase = widget.recordatoriosClase;
    if (programador == null || recordatoriosClase == null) return;
    try {
      final actividades = await widget.repositorioActividades.listar(pendientes: false);
      final horario = await widget.repositorioHorario.listar();
      await programador.sincronizarActividades(
        actividades
            .map(
              (a) => ActividadRecordatorioFuente(
                id: a.id,
                titulo: a.titulo,
                curso: a.curso,
                tipo: a.tipo.valorApi,
                fechaEntrega: a.fechaEntrega,
                completada: a.completada,
              ),
            )
            .toList(),
      );
      await recordatoriosClase.sincronizar(horario);
      if (widget.notificaciones != null) {
        final salud = RecordatorioMedicoService(
          notificaciones: widget.notificaciones!,
          preferencias: widget.preferenciasNotificaciones ?? PreferenciasNotificaciones(),
        );
        await salud.sincronizar();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    widget.auth.removeListener(_onAuthCambio);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AlmacenSesion>.value(value: widget.almacen),
        Provider<RepositorioAuth>.value(value: widget.repositorio),
        Provider<RepositorioInicio>.value(value: widget.repositorioInicio),
        Provider<RepositorioHorario>.value(value: widget.repositorioHorario),
        Provider<RepositorioActividades>.value(
          value: widget.repositorioActividades,
        ),
        Provider<RepositorioRecordatorios>.value(
          value: widget.repositorioRecordatorios,
        ),
        Provider<RepositorioServicios>.value(
          value: widget.repositorioServicios,
        ),
        Provider<RepositorioAvisos>.value(value: widget.repositorioAvisos),
        Provider<RepositorioAdminUsuarios>.value(
          value: widget.repositorioAdmin,
        ),
        Provider<RepositorioComedor>.value(value: widget.repositorioComedor),
        Provider<RepositorioMedico>.value(value: widget.repositorioMedico),
        Provider<RepositorioServicioSocial>.value(
          value: widget.repositorioSocial,
        ),

        Provider<RepositorioTransporte>.value(
          value: widget.repositorioTransporte,
        ),
        if (widget.notificaciones != null)
          Provider<NotificacionesService>.value(value: widget.notificaciones!),
        if (widget.servicioPush != null)
          Provider<ServicioDispositivoPush>.value(value: widget.servicioPush!),
        if (widget.programadorRecordatorios != null)
          Provider<ProgramadorRecordatorios>.value(value: widget.programadorRecordatorios!),
        if (widget.preferenciasNotificaciones != null)
          Provider<PreferenciasNotificaciones>.value(value: widget.preferenciasNotificaciones!),
        ChangeNotifierProvider<AuthProvider>.value(value: widget.auth),
        ChangeNotifierProvider<PerfilProvider>(
          create: (context) => PerfilProvider(
            context.read<RepositorioAuth>(),
            context.read<AuthProvider>(),
          ),
        ),
        ChangeNotifierProvider<InicioProvider>(
          create: (context) => InicioProvider(
            context.read<RepositorioInicio>(),
            context.read<AuthProvider>(),
          ),
        ),
        ChangeNotifierProvider<HorarioProvider>(
          create: (context) => HorarioProvider(
            context.read<RepositorioHorario>(),
            recordatorios: widget.recordatoriosClase,
          ),
        ),
        ChangeNotifierProvider<ActividadesProvider>(
          create: (context) => ActividadesProvider(
            context.read<RepositorioActividades>(),
            recordatorios: widget.programadorRecordatorios,
          )..cargar(),
        ),
        ChangeNotifierProvider<RecordatoriosProvider>(
          create: (context) =>
              RecordatoriosProvider(context.read<RepositorioRecordatorios>()),
        ),
        ChangeNotifierProvider<ServiciosProvider>(
          create: (context) =>
              ServiciosProvider(context.read<RepositorioServicios>()),
        ),
        ChangeNotifierProvider<AvisosProvider>(
          create: (context) =>
              AvisosProvider(context.read<RepositorioAvisos>()),
        ),
        ChangeNotifierProvider<AdminUsuariosProvider>(
          create: (context) =>
              AdminUsuariosProvider(context.read<RepositorioAdminUsuarios>()),
        ),
        ChangeNotifierProvider<ComedorProvider>(
          create: (context) => ComedorProvider(
            context.read<RepositorioComedor>(),
            recordatorios: widget.notificaciones == null
                ? null
                : RecordatorioComedorService(
                    notificaciones: widget.notificaciones!,
                    preferencias: widget.preferenciasNotificaciones ?? PreferenciasNotificaciones(),
                  ),
          )..cargarMenu(),
        ),
        ChangeNotifierProvider<MedicoProvider>(
          create: (context) =>
              MedicoProvider(context.read<RepositorioMedico>()),
        ),

        ChangeNotifierProvider<ServicioSocialProvider>(
          create: (context) =>
              ServicioSocialProvider(context.read<RepositorioServicioSocial>()),
        ),

        ChangeNotifierProvider<TransporteProvider>(
          create: (context) =>
              TransporteProvider(context.read<RepositorioTransporte>()),
        ),
      ],
      child: MaterialApp.router(
        title: 'UNA+',
        debugShowCheckedModeBanner: false,
        theme: TemaApp.claro,
        locale: const Locale('es', 'PE'),
        supportedLocales: const [Locale('es', 'PE')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: _router,
      ),
    );
  }
}
