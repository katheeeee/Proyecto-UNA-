import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../../../core/widgets/avatar_iniciales.dart';
import '../../../core/widgets/campana_avisos.dart';
import '../../actividades/providers/actividades_provider.dart';
import '../../auth/modelos/actividad.dart';
import '../../auth/providers/auth_provider.dart';
import '../../horario/modelos/bloque_horario.dart';
import '../../horario/providers/horario_provider.dart';
import '../providers/inicio_provider.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  final TextEditingController _busquedaController = TextEditingController();
  late DateTime _diaSeleccionado;
  late DateTime _inicioSemana;
  String _consulta = '';

  @override
  void initState() {
    super.initState();
    final ahora = DateTime.now();
    _diaSeleccionado = DateTime(ahora.year, ahora.month, ahora.day);
    _inicioSemana = _lunesDe(_diaSeleccionado);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<InicioProvider>().seleccionarFecha(_diaSeleccionado);
      context.read<InicioProvider>().cargar();
      context.read<HorarioProvider>().cargar();
      context.read<ActividadesProvider>().cargar();
    });
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  DateTime _lunesDe(DateTime fecha) {
    final f = DateTime(fecha.year, fecha.month, fecha.day);
    return f.subtract(Duration(days: f.weekday - DateTime.monday));
  }

  bool _mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _saludo() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  String _nombreDia(DateTime fecha) {
    const nombres = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];
    return nombres[fecha.weekday - 1];
  }

  String _fechaLarga(DateTime fecha) {
    final formato = DateFormat("d 'de' MMMM 'de' y", 'es_PE');
    return formato.format(fecha);
  }

  String _tituloFecha(DateTime fecha) {
    final hoy = DateTime.now();
    if (_mismoDia(fecha, hoy)) return 'Hoy, ${_fechaLarga(fecha)}';
    return _fechaLarga(fecha);
  }

  List<BloqueHorario> _clasesDelDia(HorarioProvider horario, DateTime dia) {
    final nombre = _nombreDia(dia);
    final lista = horario.bloques.where((b) => b.dia == nombre).toList()
      ..sort((a, b) => a.horaInicio.compareTo(b.horaInicio));
    if (_consulta.isEmpty) return lista;
    final q = _consulta.toLowerCase();
    return lista
        .where(
          (b) =>
              b.curso.toLowerCase().contains(q) ||
              b.docente.toLowerCase().contains(q) ||
              b.aula.toLowerCase().contains(q),
        )
        .toList();
  }

  List<Actividad> _actividadesDelDia(
    ActividadesProvider actividades,
    DateTime dia,
  ) {
    final lista =
        actividades.actividades
            .where((a) => _mismoDia(a.fechaEntrega.toLocal(), dia))
            .toList()
          ..sort((a, b) => a.fechaEntrega.compareTo(b.fechaEntrega));
    if (_consulta.isEmpty) return lista;
    final q = _consulta.toLowerCase();
    return lista
        .where(
          (a) =>
              a.titulo.toLowerCase().contains(q) ||
              a.curso.toLowerCase().contains(q),
        )
        .toList();
  }

  int _clasesTerminadas(List<BloqueHorario> clases) {
    final ahora = TimeOfDay.now();
    final minutosAhora = ahora.hour * 60 + ahora.minute;
    int cuenta = 0;
    for (final b in clases) {
      final partes = b.horaFin.split(':');
      if (partes.length < 2) continue;
      final h = int.tryParse(partes[0]) ?? 0;
      final m = int.tryParse(partes[1]) ?? 0;
      if (h * 60 + m <= minutosAhora) cuenta++;
    }
    return cuenta;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final inicio = context.watch<InicioProvider>();
    final horario = context.watch<HorarioProvider>();
    final actividades = context.watch<ActividadesProvider>();
    final nombre = auth.usuario?.nombreCompleto ?? 'estudiante';
    final primerNombre = nombre.trim().isEmpty
        ? 'estudiante'
        : nombre.trim().split(' ').first;
    final hoy = DateTime.now();
    final esHoy = _mismoDia(_diaSeleccionado, hoy);
    final clases = _clasesDelDia(horario, _diaSeleccionado);
    final acts = _actividadesDelDia(actividades, _diaSeleccionado);
    final hayAvisos =
        (inicio.resumen?.recordatoriosSinLeer ?? 0) > 0 ||
        (inicio.resumen?.avisosRecientes.isNotEmpty ?? false);

    return Scaffold(
      backgroundColor: TemaApp.fondoMenta,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              context.read<InicioProvider>().cargar(),
              context.read<HorarioProvider>().cargar(),
              context.read<ActividadesProvider>().cargar(),
            ]);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
            children: [
              _Encabezado(
                nombre: primerNombre,
                nombreCompleto: nombre,
                saludo: _saludo(),
                hayAvisos: hayAvisos,
                onAvisos: () => context.push(RutasApp.avisos),
              ),
              const SizedBox(height: 18),
              _BarraBusqueda(
                controller: _busquedaController,
                onChanged: (v) => setState(() => _consulta = v.trim()),
                onCalendario: () => context.go(RutasApp.horario),
              ),
              const SizedBox(height: 18),
              _TarjetaFecha(
                titulo: _tituloFecha(_diaSeleccionado),
                inicioSemana: _inicioSemana,
                diaSeleccionado: _diaSeleccionado,
                hoy: DateTime(hoy.year, hoy.month, hoy.day),
                onCambiarSemana: (delta) => setState(() {
                  _inicioSemana = _inicioSemana.add(Duration(days: 7 * delta));
                  _diaSeleccionado = _inicioSemana;
                  context.read<InicioProvider>().seleccionarFecha(
                    _diaSeleccionado,
                  );
                }),
                onSeleccionar: (dia) => setState(() {
                  _diaSeleccionado = dia;
                  context.read<InicioProvider>().seleccionarFecha(dia);
                }),
                actividades: acts,
                onMarcarEntregada: (a) => context
                    .read<ActividadesProvider>()
                    .cambiarCompletada(a, !a.completada),
                onVerDetalle: (a) =>
                    context.push(RutasApp.actividadEditar, extra: a),
              ),
              if (!horario.cargando && !horario.tieneHorario)
                _TarjetaHorarioNuevo(
                  onSubir: () => context.push(RutasApp.horarioConfig),
                ),
              if (!horario.cargando && !horario.tieneHorario)
                const SizedBox(height: 18),
              _TarjetaCursos(
                titulo: esHoy
                    ? 'Cursos de hoy'
                    : 'Cursos del ${_nombreDia(_diaSeleccionado).toLowerCase()}',
                clases: clases,
                esHoy: esHoy,
                terminadas: esHoy ? _clasesTerminadas(clases) : 0,
                onVerHorario: () => context.go(RutasApp.horario),
              ),
              const SizedBox(height: 18),
              _TarjetaServicios(
                onVerTodo: () => context.push(RutasApp.servicios),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({
    required this.nombre,
    required this.nombreCompleto,
    required this.saludo,
    required this.hayAvisos,
    required this.onAvisos,
  });
  final String nombre;
  final String nombreCompleto;
  final String saludo;
  final bool hayAvisos;
  final VoidCallback onAvisos;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AvatarIniciales(nombre: nombreCompleto, radio: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                saludo,
                style: const TextStyle(
                  color: TemaApp.textoSecundario,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                nombre,
                style: const TextStyle(
                  color: TemaApp.verdeOscuro,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        CampanaAvisos(haySinLeer: hayAvisos, onTap: onAvisos),
      ],
    );
  }
}

class _BarraBusqueda extends StatelessWidget {
  const _BarraBusqueda({
    required this.controller,
    required this.onChanged,
    required this.onCalendario,
  });
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onCalendario;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: TemaApp.blanco,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              decoration: const InputDecoration(
                hintText: 'Buscar cursos o actividades…',
                prefixIcon: Icon(Icons.search, color: TemaApp.textoSecundario),
                filled: true,
                fillColor: TemaApp.blanco,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: TemaApp.menta, width: 1.2),
                ),
                contentPadding: EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Material(
          color: TemaApp.blanco,
          borderRadius: BorderRadius.circular(14),
          elevation: 0.5,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onCalendario,
            child: const SizedBox(
              width: 50,
              height: 50,
              child: Icon(
                Icons.calendar_month_outlined,
                color: TemaApp.verdeOscuro,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TarjetaFecha extends StatelessWidget {
  const _TarjetaFecha({
    required this.titulo,
    required this.inicioSemana,
    required this.diaSeleccionado,
    required this.hoy,
    required this.onCambiarSemana,
    required this.onSeleccionar,
    required this.actividades,
    required this.onMarcarEntregada,
    required this.onVerDetalle,
  });

  final String titulo;
  final DateTime inicioSemana;
  final DateTime diaSeleccionado;
  final DateTime hoy;
  final ValueChanged<int> onCambiarSemana;
  final ValueChanged<DateTime> onSeleccionar;
  final List<Actividad> actividades;
  final ValueChanged<Actividad> onMarcarEntregada;
  final ValueChanged<Actividad> onVerDetalle;

  bool _mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final dias = List.generate(7, (i) => inicioSemana.add(Duration(days: i)));
    const abreviaturas = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    return Container(
      decoration: BoxDecoration(
        color: TemaApp.menta.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    color: TemaApp.verdeOscuro,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _FlechaSemana(
                icono: Icons.chevron_left,
                onTap: () => onCambiarSemana(-1),
              ),
              const SizedBox(width: 6),
              _FlechaSemana(
                icono: Icons.chevron_right,
                onTap: () => onCambiarSemana(1),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final dia = dias[i];
              final seleccionado = _mismoDia(dia, diaSeleccionado);
              final esHoy = _mismoDia(dia, hoy);
              return GestureDetector(
                onTap: () => onSeleccionar(dia),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 40,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: seleccionado ? TemaApp.verdeOscuro : TemaApp.blanco,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: esHoy && !seleccionado
                          ? TemaApp.verdeOscuro
                          : Colors.transparent,
                      width: 1.4,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        abreviaturas[i],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: seleccionado
                              ? TemaApp.crema
                              : TemaApp.textoSecundario,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${dia.day}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: seleccionado
                              ? TemaApp.crema
                              : TemaApp.verdeOscuro,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          if (actividades.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: TemaApp.blanco.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Sin actividades este día',
                style: TextStyle(color: TemaApp.textoSecundario),
              ),
            )
          else
            SizedBox(
              height: 118,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: actividades.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final a = actividades[index];
                  return _TarjetaActividadMini(
                    actividad: a,
                    onMarcarEntregada: () => onMarcarEntregada(a),
                    onVerDetalle: () => onVerDetalle(a),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _FlechaSemana extends StatelessWidget {
  const _FlechaSemana({required this.icono, required this.onTap});
  final IconData icono;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: TemaApp.blanco.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icono, size: 18, color: TemaApp.verdeOscuro),
      ),
    );
  }
}

class _TarjetaActividadMini extends StatelessWidget {
  const _TarjetaActividadMini({
    required this.actividad,
    required this.onMarcarEntregada,
    required this.onVerDetalle,
  });
  final Actividad actividad;
  final VoidCallback onMarcarEntregada;
  final VoidCallback onVerDetalle;

  @override
  Widget build(BuildContext context) {
    final ahora = DateTime.now();
    final vencida =
        !actividad.completada && actividad.fechaEntrega.isBefore(ahora);
    final hora = DateFormat('HH:mm').format(actividad.fechaEntrega.toLocal());
    final colorHora = vencida ? const Color(0xFFD96C6C) : TemaApp.verdeOscuro;
    return Container(
      width: 190,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TemaApp.blanco,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.assignment_outlined, size: 18, color: colorHora),
              const SizedBox(width: 6),
              Text(
                hora,
                style: TextStyle(
                  color: colorHora,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 24,
                height: 24,
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_horiz,
                    size: 18,
                    color: TemaApp.textoSecundario,
                  ),
                  onSelected: (v) {
                    if (v == 'marcar') onMarcarEntregada();
                    if (v == 'detalle') onVerDetalle();
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'marcar',
                      child: Text(
                        actividad.completada
                            ? 'Marcar como pendiente'
                            : 'Marcar como entregada',
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'detalle',
                      child: Text('Ver detalle'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            actividad.titulo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: TemaApp.verdeOscuro,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const Spacer(),
          Text(
            actividad.curso,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: TemaApp.textoSecundario,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaHorarioNuevo extends StatelessWidget {
  const _TarjetaHorarioNuevo({required this.onSubir});

  final VoidCallback onSubir;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TemaApp.blanco,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: TemaApp.bordeSuave),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: TemaApp.menta.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.photo_camera_outlined,
                  color: TemaApp.verdeOscuro,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Configura tu horario',
                  style: TextStyle(
                    color: TemaApp.verdeOscuro,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Sube una foto de tu horario o registra tus clases para ver tus cursos del día.',
            style: TextStyle(
              color: TemaApp.textoSecundario,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onSubir,
            icon: const Icon(Icons.upload_outlined, size: 18),
            label: const Text('Subir horario'),
          ),
        ],
      ),
    );
  }
}

class _TarjetaCursos extends StatelessWidget {
  const _TarjetaCursos({
    required this.titulo,
    required this.clases,
    required this.esHoy,
    required this.terminadas,
    required this.onVerHorario,
  });
  final String titulo;
  final List<BloqueHorario> clases;
  final bool esHoy;
  final int terminadas;
  final VoidCallback onVerHorario;

  @override
  Widget build(BuildContext context) {
    final total = clases.length;
    final progreso = total == 0 ? 0.0 : (terminadas.clamp(0, total) / total);
    return Container(
      decoration: BoxDecoration(
        color: TemaApp.blanco,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 90,
            child: _OndasMenta(),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titulo,
                            style: const TextStyle(
                              color: TemaApp.verdeOscuro,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$total ${total == 1 ? 'clase' : 'clases'} programadas',
                            style: const TextStyle(
                              color: TemaApp.textoSecundario,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _AnilloProgreso(
                      progreso: progreso,
                      etiqueta: esHoy ? '$terminadas/$total' : '$total',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (clases.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      'No tienes clases programadas para este día.',
                      style: TextStyle(color: TemaApp.textoSecundario),
                    ),
                  )
                else
                  ...clases.map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: TemaApp.menta.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.access_time_rounded,
                              color: TemaApp.verdeOscuro,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.curso,
                                  style: const TextStyle(
                                    color: TemaApp.verdeOscuro,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  [b.aula, b.docente]
                                      .where((e) => e.trim().isNotEmpty)
                                      .join(' · '),
                                  style: const TextStyle(
                                    color: TemaApp.textoSecundario,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${b.horaInicio} - ${b.horaFin}',
                            style: const TextStyle(
                              color: TemaApp.verdeOscuro,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(
                    onPressed: onVerHorario,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: const Text('Ver horario'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnilloProgreso extends StatelessWidget {
  const _AnilloProgreso({required this.progreso, required this.etiqueta});
  final double progreso;
  final String etiqueta;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 58,
      height: 58,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: 1,
            strokeWidth: 6,
            color: TemaApp.menta.withValues(alpha: 0.45),
          ),
          CircularProgressIndicator(
            value: progreso,
            strokeWidth: 6,
            color: TemaApp.verdePrincipal,
            strokeCap: StrokeCap.round,
          ),
          Text(
            etiqueta,
            style: const TextStyle(
              color: TemaApp.verdeOscuro,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _OndasMenta extends StatelessWidget {
  const _OndasMenta();
  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _OndasPainter());
  }
}

class _OndasPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = TemaApp.menta.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (var i = 0; i < 4; i++) {
      final path = Path();
      final y = size.height * (0.35 + i * 0.18);
      path.moveTo(0, y);
      for (double x = 0; x <= size.width; x += 1) {
        path.lineTo(
          x,
          y + math.sin((x / size.width * 2 * math.pi) + i * 0.6) * 8,
        );
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TarjetaServicios extends StatelessWidget {
  const _TarjetaServicios({required this.onVerTodo});
  final VoidCallback onVerTodo;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TemaApp.blanco,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Servicios y avisos',
                  style: TextStyle(
                    color: TemaApp.verdeOscuro,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onVerTodo,
                child: const Text(
                  'Ver todo',
                  style: TextStyle(
                    color: TemaApp.verdePrincipal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 132,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              children: [
                _Acceso(
                  icono: Icons.directions_bus_outlined,
                  etiqueta: 'Transporte universitario',
                  onTap: () => context.push(RutasApp.transporte),
                ),
                _Acceso(
                  icono: Icons.restaurant_outlined,
                  etiqueta: 'Comedor universitario',
                  onTap: () => context.push(RutasApp.comedor),
                ),
                _Acceso(
                  icono: Icons.medical_services_outlined,
                  etiqueta: 'Servicio médico',
                  onTap: () => context.push(RutasApp.medico),
                ),
                _Acceso(
                  icono: Icons.volunteer_activism_outlined,
                  etiqueta: 'Servicio social',
                  onTap: () => context.push(RutasApp.servicioSocial),
                ),
                _Acceso(
                  icono: Icons.campaign_outlined,
                  etiqueta: 'Avisos',
                  onTap: () => context.push(RutasApp.avisos),
                ),
                _Acceso(
                  icono: Icons.grid_view_outlined,
                  etiqueta: 'Ver todo',
                  onTap: onVerTodo,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Acceso extends StatelessWidget {
  const _Acceso({
    required this.icono,
    required this.etiqueta,
    required this.onTap,
  });
  final IconData icono;
  final String etiqueta;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: TemaApp.menta.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: Icon(icono, color: TemaApp.verdeOscuro),
              ),
              const SizedBox(height: 8),
              Text(
                etiqueta,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: TemaApp.textoSecundario,
                  fontSize: 11,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
