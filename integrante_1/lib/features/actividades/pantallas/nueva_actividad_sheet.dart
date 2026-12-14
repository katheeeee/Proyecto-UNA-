import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/notificaciones/preferencias_notificaciones.dart';
import '../../../core/tema.dart';
import '../../auth/modelos/actividad.dart';
import '../../horario/providers/horario_provider.dart';
import '../../horario/utilidades/curso_en_curso.dart';
import '../providers/actividades_provider.dart';
import '../../inicio/providers/inicio_provider.dart';

Future<void> mostrarFormularioNuevaActividad(
  BuildContext context, {
  DateTime? fechaInicial,
}) {
  final ahora = DateTime.now();
  final base = fechaInicial ?? DateTime(ahora.year, ahora.month, ahora.day);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _NuevaActividadSheet(fechaInicial: base),
  );
}

class _NuevaActividadSheet extends StatefulWidget {
  const _NuevaActividadSheet({required this.fechaInicial});
  final DateTime fechaInicial;

  @override
  State<_NuevaActividadSheet> createState() => _NuevaActividadSheetState();
}

class _NuevaActividadSheetState extends State<_NuevaActividadSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _descripcion = TextEditingController();
  String? _curso;
  bool _cursoManual = false;
  bool _sugerenciaAplicada = false;
  late DateTime _fecha;
  TimeOfDay _hora = const TimeOfDay(hour: 23, minute: 59);
  bool _guardando = false;
  bool _cincoMinutos = false;

  @override
  void initState() {
    super.initState();
    _fecha = DateTime(
      widget.fechaInicial.year,
      widget.fechaInicial.month,
      widget.fechaInicial.day,
    );
    final horario = context.read<HorarioProvider>();
    if (horario.bloques.isEmpty) {
      horario.cargar();
    }
    _cargarPreferenciaCincoMin();
  }

  Future<void> _cargarPreferenciaCincoMin() async {
    final prefs = context.read<PreferenciasNotificaciones?>();
    if (prefs == null) return;
    final valor = await prefs.cincoMinutosAntes();
    if (!mounted) return;
    setState(() => _cincoMinutos = valor);
  }

  @override
  void dispose() {
    _titulo.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  DateTime get _fechaEntrega =>
      DateTime(_fecha.year, _fecha.month, _fecha.day, _hora.hour, _hora.minute);

  List<String> _cursosDisponibles(
    HorarioProvider horario,
    ActividadesProvider actividades,
  ) {
    final set = <String>{};
    for (final b in horario.bloques) {
      final n = b.curso.trim();
      if (n.isNotEmpty) set.add(n);
    }
    for (final a in actividades.actividades) {
      final n = a.curso.trim();
      if (n.isNotEmpty) set.add(n);
    }
    final lista = set.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return lista;
  }

  String _fmtFecha(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  String _fmtHora(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickFecha() async {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final inicial = _fecha.isBefore(hoy) ? hoy : _fecha;
    final v = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: hoy,
      lastDate: DateTime(ahora.year + 5),
    );
    if (v != null) setState(() => _fecha = v);
  }

  Future<void> _pickHora() async {
    final v = await showTimePicker(context: context, initialTime: _hora);
    if (v != null) setState(() => _hora = v);
  }

  void _msg(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_curso == null || _curso!.trim().isEmpty) {
      _msg('Selecciona un curso.');
      return;
    }
    final entrega = _fechaEntrega;
    if (entrega.isBefore(DateTime.now())) {
      _msg('La fecha de entrega no puede ser anterior a ahora.');
      return;
    }
    setState(() => _guardando = true);
    final provider = context.read<ActividadesProvider>();
    final ok = await provider.guardar(
      titulo: _titulo.text,
      curso: _curso!,
      tipo: TipoActividad.tarea,
      fechaEntrega: entrega,
      descripcion: _descripcion.text,
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => _guardando = false);
      _msg(provider.error ?? 'No se pudo guardar la actividad.');
      return;
    }

    final notificaciones = context.read<NotificacionesService?>();
    if (notificaciones != null) {
      final permiso = await notificaciones.solicitarPermiso();
      if (permiso) {
        await notificaciones.solicitarPermisoAlarmasExactas();
        final exactas = await notificaciones.alarmasExactasPermitidas();
        if (!exactas && mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('Sin alarmas exactas: los recordatorios se programarán de forma aproximada.')));
        }
      }
    }

    if (!mounted) return;
    context.read<InicioProvider>().cargar();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Actividad agregada')));
  }

  @override
  Widget build(BuildContext context) {
    final horario = context.watch<HorarioProvider>();
    final actividades = context.watch<ActividadesProvider>();
    final cursos = _cursosDisponibles(horario, actividades);
    final sugerido = cursoSugeridoAhora(horario.bloques);
    if (!_cursoManual && _curso == null && sugerido != null && !_sugerenciaAplicada) {
      _sugerenciaAplicada = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _cursoManual || _curso != null) return;
        setState(() => _curso = sugerido);
      });
    }
    final valorCurso = (_curso != null && cursos.contains(_curso))
        ? _curso
        : null;
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.92,
        minChildSize: 0.6,
        maxChildSize: 0.96,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: TemaApp.blanco,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD7E2E1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
                      children: [
                        const Text(
                          'Nueva actividad',
                          style: TextStyle(
                            color: TemaApp.verdeOscuro,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 18),
                        DropdownButtonFormField<String>(
                          key: ValueKey('curso-${_curso ?? ''}-${cursos.length}'),
                          initialValue: valorCurso,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Curso',
                            prefixIcon: Icon(Icons.book_outlined),
                          ),
                          items: cursos
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(() {
                            _cursoManual = true;
                            _curso = v;
                          }),
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Selecciona un curso'
                              : null,
                        ),
                        if (_curso != null && !_cursoManual)
                          const Padding(
                            padding: EdgeInsets.only(top: 6, left: 4),
                            child: Text(
                              'Sugerido por tu horario (puedes cambiarlo)',
                              style: TextStyle(
                                color: TemaApp.textoSecundario,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _titulo,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Título de la actividad',
                            prefixIcon: Icon(Icons.title_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresa el título'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        Text('Recordatorios',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        const Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Chip(label: Text('Según tipo (automático)')),
                            Chip(label: Text('Al vencer (siempre)')),
                          ],
                        ),
                        const SizedBox(height: 4),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _cincoMinutos,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text('5 minutos antes'),
                          subtitle: const Text('Opcional (puedes cambiarlo en Perfil > Notificaciones)'),
                          onChanged: (v) async {
                            final valor = v ?? false;
                            setState(() => _cincoMinutos = valor);
                            final prefs = context.read<PreferenciasNotificaciones?>();
                            await prefs?.setCincoMinutosAntes(valor);
                          },
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _descripcion,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Descripción (opcional)',
                            alignLabelWithHint: true,
                            prefixIcon: Icon(Icons.notes_outlined),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: _pickFecha,
                                borderRadius: BorderRadius.circular(12),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Fecha de entrega',
                                    prefixIcon: Icon(
                                      Icons.calendar_today_outlined,
                                    ),
                                  ),
                                  child: Text(_fmtFecha(_fecha)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: _pickHora,
                                borderRadius: BorderRadius.circular(12),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Hora de entrega',
                                    prefixIcon: Icon(Icons.access_time),
                                  ),
                                  child: Text(_fmtHora(_hora)),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),
                        FilledButton(
                          onPressed: _guardando ? null : _guardar,
                          child: _guardando
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: TemaApp.crema,
                                  ),
                                )
                              : const Text('Guardar'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: _guardando
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('Cancelar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
