import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../../../core/widgets/avatar_iniciales.dart';
import '../../../core/widgets/campana_avisos.dart';
import '../../actividades/providers/actividades_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../modelos/bloque_horario.dart';
import '../providers/horario_provider.dart';
import '../../inicio/providers/inicio_provider.dart';

class HorarioScreen extends StatefulWidget {
  const HorarioScreen({super.key});

  @override
  State<HorarioScreen> createState() => _HorarioScreenState();
}

class _HorarioScreenState extends State<HorarioScreen> {
  late DateTime _mesVisible;
  late DateTime _diaSeleccionado;

  static const List<String> _dias = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  @override
  void initState() {
    super.initState();
    final ahora = DateTime.now();
    _diaSeleccionado = DateTime(ahora.year, ahora.month, ahora.day);
    _mesVisible = DateTime(ahora.year, ahora.month);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HorarioProvider>().cargar();
      context.read<ActividadesProvider>().cargar();
      context.read<InicioProvider>().cargar();
    });
  }

  bool _mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _nombreDia(DateTime fecha) => _dias[fecha.weekday - 1];

  List<BloqueHorario> _clasesDelDia(HorarioProvider provider, DateTime dia) {
    final nombre = _nombreDia(dia);
    final lista = provider.bloques.where((b) => b.dia == nombre).toList()
      ..sort((a, b) => a.horaInicio.compareTo(b.horaInicio));
    return lista;
  }

  bool _tieneClases(HorarioProvider provider, DateTime dia) {
    final nombre = _nombreDia(dia);
    return provider.bloques.any((b) => b.dia == nombre);
  }

  bool _tieneEntregas(ActividadesProvider acts, DateTime dia) {
    return acts.actividades.any(
      (a) => _mismoDia(a.fechaEntrega.toLocal(), dia),
    );
  }

  Future<void> _seleccionarMes() async {
    final seleccionado = await showDialog<DateTime>(
      context: context,
      builder: (context) => _DialogoMesAnio(inicial: _mesVisible),
    );
    if (seleccionado == null) return;
    setState(() {
      _mesVisible = DateTime(seleccionado.year, seleccionado.month);
      if (_diaSeleccionado.year != _mesVisible.year ||
          _diaSeleccionado.month != _mesVisible.month) {
        _diaSeleccionado = DateTime(_mesVisible.year, _mesVisible.month, 1);
      }
    });
  }

  String _estadoClase(BloqueHorario b, DateTime dia) {
    final hoy = DateTime.now();
    if (!_mismoDia(dia, hoy)) return 'Programada';
    final ahora = TimeOfDay.now();
    final minAhora = ahora.hour * 60 + ahora.minute;
    int parse(String h) {
      final p = h.split(':');
      return (int.tryParse(p[0]) ?? 0) * 60 +
          (int.tryParse(p.length > 1 ? p[1] : '0') ?? 0);
    }

    final ini = parse(b.horaInicio);
    final fin = parse(b.horaFin);
    if (minAhora >= ini && minAhora < fin) return 'En curso';
    if (minAhora < ini) return 'Próxima';
    return 'Finalizada';
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _confirmarEliminar(BloqueHorario bloque) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar clase'),
        content: Text('¿Eliminar "${bloque.curso}" del horario?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    final ok = await context.read<HorarioProvider>().eliminar(bloque.id);
    if (!mounted) return;
    _mensaje(
      ok
          ? 'Clase eliminada'
          : (context.read<HorarioProvider>().error ?? 'No se pudo eliminar'),
    );
  }

  Future<void> _toggleRecordatorio(BloqueHorario bloque) async {
    final provider = context.read<HorarioProvider>();
    try {
      if (provider.recordatorioActivo(bloque.id)) {
        await provider.desactivarRecordatorio(bloque.id);
        _mensaje('Recordatorio desactivado');
        return;
      }
      if (!await provider.activarRecordatorio(bloque)) {
        _mensaje('Debes permitir las notificaciones en tu dispositivo');
        return;
      }
      _mensaje('Notificación programada para ${bloque.curso}');
    } catch (e) {
      _mensaje('No se pudo programar: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final horario = context.watch<HorarioProvider>();
    final acts = context.watch<ActividadesProvider>();
    final inicio = context.watch<InicioProvider>();
    final nombre = auth.usuario?.nombreCompleto ?? 'estudiante';
    final hayAvisos =
        (inicio.resumen?.recordatoriosSinLeer ?? 0) > 0 ||
        (inicio.resumen?.avisosRecientes.isNotEmpty ?? false);
    final clases = _clasesDelDia(horario, _diaSeleccionado);
    final mesLabel = DateFormat('MMMM y', 'es_PE').format(_mesVisible);
    final mesCapitalizado = mesLabel.isEmpty
        ? mesLabel
        : '${mesLabel[0].toUpperCase()}${mesLabel.substring(1)}';

    return Scaffold(
      backgroundColor: TemaApp.fondoMenta,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => context.read<HorarioProvider>().cargar(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
            children: [
              Row(
                children: [
                  AvatarIniciales(nombre: nombre, radio: 22),
                  const Spacer(),
                  CampanaAvisos(
                    haySinLeer: hayAvisos,
                    onTap: () => context.push(RutasApp.avisos),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Horario',
                style: TextStyle(
                  color: TemaApp.verdeOscuro,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _seleccionarMes,
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: TemaApp.blanco,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                mesCapitalizado,
                                style: const TextStyle(
                                  color: TemaApp.verdeOscuro,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: TemaApp.verdeOscuro,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Material(
                    color: TemaApp.verdeOscuro,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => context.push(RutasApp.horarioConfig),
                      child: const SizedBox(
                        width: 46,
                        height: 46,
                        child: Icon(
                          Icons.edit_outlined,
                          color: TemaApp.cremaLogo,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _CalendarioMensual(
                mes: _mesVisible,
                diaSeleccionado: _diaSeleccionado,
                tieneClases: (d) => _tieneClases(horario, d),
                tieneEntregas: (d) => _tieneEntregas(acts, d),
                onSeleccionar: (d) => setState(() => _diaSeleccionado = d),
              ),
              const SizedBox(height: 18),
              if (horario.cargando && horario.bloques.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (clases.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: TemaApp.blanco,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Text(
                    'Sin clases este día',
                    style: TextStyle(color: TemaApp.textoSecundario),
                  ),
                )
              else
                ...clases.map(
                  (b) => _TarjetaClase(
                    bloque: b,
                    estado: _estadoClase(b, _diaSeleccionado),
                    recordatorioActivo: horario.recordatorioActivo(b.id),
                    onDetalle: () =>
                        context.push(RutasApp.horarioEditar, extra: b),
                    onEliminar: () => _confirmarEliminar(b),
                    onRecordatorio: () => _toggleRecordatorio(b),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalendarioMensual extends StatelessWidget {
  const _CalendarioMensual({
    required this.mes,
    required this.diaSeleccionado,
    required this.tieneClases,
    required this.tieneEntregas,
    required this.onSeleccionar,
  });
  final DateTime mes;
  final DateTime diaSeleccionado;
  final bool Function(DateTime) tieneClases;
  final bool Function(DateTime) tieneEntregas;
  final ValueChanged<DateTime> onSeleccionar;

  bool _mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final primero = DateTime(mes.year, mes.month, 1);
    final diasMes = DateTime(mes.year, mes.month + 1, 0).day;
    final inicioSemana = primero.weekday - DateTime.monday;
    final totalCeldas = inicioSemana + diasMes;
    final filas = (totalCeldas / 7).ceil();
    final hoy = DateTime.now();
    const letras = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TemaApp.blanco,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            children: letras
                .map(
                  (l) => Expanded(
                    child: Center(
                      child: Text(
                        l,
                        style: const TextStyle(
                          color: TemaApp.textoSecundario,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          ...List.generate(filas, (fila) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: List.generate(7, (col) {
                  final indice = fila * 7 + col - inicioSemana + 1;
                  if (indice < 1 || indice > diasMes) {
                    return const Expanded(child: SizedBox(height: 40));
                  }
                  final dia = DateTime(mes.year, mes.month, indice);
                  final seleccionado = _mismoDia(dia, diaSeleccionado);
                  final esHoy = _mismoDia(dia, hoy);
                  final conClases = tieneClases(dia);
                  final conEntregas = tieneEntregas(dia);
                  Color fondo = const Color(0xFFF1F4F4);
                  Color texto = TemaApp.verdeOscuro;
                  Border? borde;
                  if (conEntregas && !conClases && !seleccionado) {
                    fondo = const Color(0xFFEDE6C9);
                  }
                  if (conClases && !seleccionado) {
                    fondo = TemaApp.menta.withValues(alpha: 0.8);
                  }
                  if (seleccionado) {
                    fondo = TemaApp.verdeOscuro;
                    texto = TemaApp.crema;
                  } else if (esHoy) {
                    borde = Border.all(color: TemaApp.verdeOscuro, width: 1.4);
                  }
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => onSeleccionar(dia),
                      child: Center(
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: fondo,
                            shape: BoxShape.circle,
                            border: borde,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$indice',
                            style: TextStyle(
                              color: texto,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _TarjetaClase extends StatelessWidget {
  const _TarjetaClase({
    required this.bloque,
    required this.estado,
    required this.recordatorioActivo,
    required this.onDetalle,
    required this.onEliminar,
    required this.onRecordatorio,
  });
  final BloqueHorario bloque;
  final String estado;
  final bool recordatorioActivo;
  final VoidCallback onDetalle;
  final VoidCallback onEliminar;
  final VoidCallback onRecordatorio;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TemaApp.verdePrincipal,
        borderRadius: BorderRadius.circular(24),
      ),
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
                      bloque.curso,
                      style: const TextStyle(
                        color: TemaApp.crema,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      [
                        bloque.aula,
                        bloque.docente,
                      ].where((e) => e.trim().isNotEmpty).join(' · '),
                      style: const TextStyle(
                        color: Color(0xFFDCEDEA),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: TemaApp.blanco,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onDetalle,
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      Icons.arrow_outward_rounded,
                      color: TemaApp.verdeOscuro,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.access_time_rounded,
                color: TemaApp.cremaLogo,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                '${bloque.horaInicio} - ${bloque.horaFin}',
                style: const TextStyle(
                  color: TemaApp.crema,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _AccionClase(
                icono: recordatorioActivo
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_outlined,
                onTap: onRecordatorio,
              ),
              const SizedBox(width: 8),
              _AccionClase(icono: Icons.delete_outline, onTap: onEliminar),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: TemaApp.verdeOscuro.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  estado,
                  style: const TextStyle(
                    color: TemaApp.crema,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccionClase extends StatelessWidget {
  const _AccionClase({required this.icono, required this.onTap});
  final IconData icono;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: TemaApp.blanco.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icono, color: TemaApp.crema, size: 18),
      ),
    );
  }
}

class _DialogoMesAnio extends StatefulWidget {
  const _DialogoMesAnio({required this.inicial});
  final DateTime inicial;
  @override
  State<_DialogoMesAnio> createState() => _DialogoMesAnioState();
}

class _DialogoMesAnioState extends State<_DialogoMesAnio> {
  late int _anio;
  late int _mes;
  static const _meses = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  @override
  void initState() {
    super.initState();
    _anio = widget.inicial.year;
    _mes = widget.inicial.month;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Seleccionar mes'),
      content: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<int>(
              initialValue: _mes,
              items: List.generate(
                12,
                (i) => DropdownMenuItem(value: i + 1, child: Text(_meses[i])),
              ),
              onChanged: (v) => setState(() => _mes = v ?? _mes),
              decoration: const InputDecoration(labelText: 'Mes'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<int>(
              initialValue: _anio,
              items: List.generate(7, (i) => DateTime.now().year - 2 + i)
                  .map((a) => DropdownMenuItem(value: a, child: Text('$a')))
                  .toList(),
              onChanged: (v) => setState(() => _anio = v ?? _anio),
              decoration: const InputDecoration(labelText: 'Año'),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(DateTime(_anio, _mes)),
          child: const Text('Aceptar'),
        ),
      ],
    );
  }
}
