import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/tema.dart';
import '../../auth/modelos/actividad.dart';
import '../../horario/providers/horario_provider.dart';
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
  late DateTime _fecha;
  TimeOfDay _hora = const TimeOfDay(hour: 23, minute: 59);
  bool _unDiaAntes = false;
  bool _unaHoraAntes = false;
  bool _personalizado = false;
  Duration _duracionPersonalizada = const Duration(hours: 2);
  bool _guardando = false;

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

  Future<void> _pickPersonalizado() async {
    final opciones = <Duration>[
      const Duration(minutes: 30),
      const Duration(hours: 2),
      const Duration(hours: 6),
      const Duration(hours: 12),
      const Duration(days: 2),
      const Duration(days: 3),
    ];
    final seleccionado = await showModalBottomSheet<Duration>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  'Recordarme antes',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              ...opciones.map(
                (d) => ListTile(
                  title: Text(_etiquetaDuracion(d)),
                  onTap: () => Navigator.of(context).pop(d),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (seleccionado != null) {
      setState(() {
        _duracionPersonalizada = seleccionado;
        _personalizado = true;
      });
    }
  }

  String _etiquetaDuracion(Duration d) {
    if (d.inDays >= 1) {
      return '${d.inDays} ${d.inDays == 1 ? 'día' : 'días'} antes';
    }
    if (d.inHours >= 1) {
      return '${d.inHours} ${d.inHours == 1 ? 'hora' : 'horas'} antes';
    }
    return '${d.inMinutes} minutos antes';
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

    final anticipaciones = <Duration>[];
    if (_unDiaAntes) anticipaciones.add(const Duration(days: 1));
    if (_unaHoraAntes) anticipaciones.add(const Duration(hours: 1));
    if (_personalizado) anticipaciones.add(_duracionPersonalizada);
    if (anticipaciones.isNotEmpty) {
      final notif = NotificacionesService();
      await notif.solicitarPermiso();
      final idBase = provider.actividades
          .where(
            (a) =>
                a.titulo == _titulo.text.trim() &&
                a.curso == _curso &&
                a.fechaEntrega == entrega,
          )
          .map((a) => a.id)
          .cast<String?>()
          .firstWhere((_) => true, orElse: () => null);
      final clave =
          idBase ?? '${_titulo.text.trim()}-${entrega.toIso8601String()}';
      for (var i = 0; i < anticipaciones.length; i++) {
        await notif.programarRecordatorioActividad(
          id: notif.idRecordatorioActividad(clave, i),
          tituloActividad: _titulo.text.trim(),
          curso: _curso!,
          fechaEntrega: entrega,
          anticipacion: anticipaciones[i],
        );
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
                          onChanged: (v) => setState(() => _curso = v),
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Selecciona un curso'
                              : null,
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
                        const SizedBox(height: 18),
                        const Text(
                          'Recordarme',
                          style: TextStyle(
                            color: TemaApp.verdeOscuro,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilterChip(
                              label: const Text('1 día antes'),
                              selected: _unDiaAntes,
                              onSelected: (v) =>
                                  setState(() => _unDiaAntes = v),
                              selectedColor: TemaApp.menta,
                              checkmarkColor: TemaApp.verdeOscuro,
                            ),
                            FilterChip(
                              label: const Text('1 hora antes'),
                              selected: _unaHoraAntes,
                              onSelected: (v) =>
                                  setState(() => _unaHoraAntes = v),
                              selectedColor: TemaApp.menta,
                              checkmarkColor: TemaApp.verdeOscuro,
                            ),
                            FilterChip(
                              label: Text(
                                _personalizado
                                    ? 'Personalizado (${_etiquetaDuracion(_duracionPersonalizada)})'
                                    : 'Personalizado',
                              ),
                              selected: _personalizado,
                              onSelected: (v) {
                                if (v) {
                                  _pickPersonalizado();
                                } else {
                                  setState(() => _personalizado = false);
                                }
                              },
                              selectedColor: TemaApp.menta,
                              checkmarkColor: TemaApp.verdeOscuro,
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
