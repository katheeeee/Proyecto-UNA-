import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/tema.dart';
import '../../auth/modelos/actividad.dart';
import '../../horario/providers/horario_provider.dart';
import '../../horario/utilidades/curso_en_curso.dart';
import '../providers/actividades_provider.dart';

class ActividadFormScreen extends StatefulWidget {
  const ActividadFormScreen({super.key, this.actividad});
  final Actividad? actividad;

  @override
  State<ActividadFormScreen> createState() => _ActividadFormScreenState();
}

class _ActividadFormScreenState extends State<ActividadFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titulo;
  late final TextEditingController _curso;
  late final TextEditingController _descripcion;
  late TipoActividad _tipo;
  late DateTime _fecha;
  late TimeOfDay _hora;
  bool _cursoManual = false;
  bool _sugerenciaAplicada = false;

  bool get _editando => widget.actividad != null;

  @override
  void initState() {
    super.initState();
    final a = widget.actividad;
    _titulo = TextEditingController(text: a?.titulo ?? '');
    _curso = TextEditingController(text: a?.curso ?? '');
    _descripcion = TextEditingController(text: a?.descripcion ?? '');
    _tipo = a?.tipo ?? TipoActividad.tarea;
    final base = a?.fechaEntrega ?? DateTime.now().add(const Duration(days: 1));
    _fecha = DateTime(base.year, base.month, base.day);
    _hora = TimeOfDay(hour: base.hour, minute: base.minute);
    if (a == null) {
      final horario = context.read<HorarioProvider>();
      if (horario.bloques.isEmpty) horario.cargar();
    }
  }

  @override
  void dispose() {
    _titulo.dispose();
    _curso.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  DateTime get _fechaEntrega => DateTime(_fecha.year, _fecha.month, _fecha.day, _hora.hour, _hora.minute);

  Future<void> _pickFecha() async {
    final v = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (v != null) setState(() => _fecha = v);
  }

  Future<void> _pickHora() async {
    final v = await showTimePicker(context: context, initialTime: _hora);
    if (v != null) setState(() => _hora = v);
  }

  String _fmtFecha(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  String _fmtHora(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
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
    final provider = context.read<ActividadesProvider>();
    final ok = await provider.guardar(
      id: widget.actividad?.id,
      titulo: _titulo.text,
      curso: _curso.text,
      tipo: _tipo,
      fechaEntrega: _fechaEntrega,
      descripcion: _descripcion.text,
      completada: widget.actividad?.completada ?? false,
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_editando ? 'Actividad actualizada.' : 'Actividad registrada.')));
      context.pop();
    } else {
      _msg(provider.error ?? 'No se pudo guardar la actividad.');
    }
  }

  void _msg(String t) {
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(t)));
  }

  @override
  Widget build(BuildContext context) {
    final guardando = context.watch<ActividadesProvider>().guardando;
    if (!_editando && !_cursoManual && _curso.text.isEmpty) {
      final sugerido = cursoSugeridoAhora(
        context.watch<HorarioProvider>().bloques,
      );
      if (sugerido != null && !_sugerenciaAplicada) {
        _sugerenciaAplicada = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _cursoManual || _curso.text.isNotEmpty) return;
          setState(() => _curso.text = sugerido);
        });
      }
    }
    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar actividad' : 'Nueva actividad')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Datos de la actividad',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text('Registra tareas, evaluaciones o actividades.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: TemaApp.textoSecundario)),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _titulo,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(labelText: 'Título', prefixIcon: Icon(Icons.title_outlined)),
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa el título' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _curso,
                          textCapitalization: TextCapitalization.words,
                          onChanged: (_) {
                            if (!_cursoManual && !_editando) {
                              setState(() => _cursoManual = true);
                            }
                          },
                          decoration: const InputDecoration(labelText: 'Curso', prefixIcon: Icon(Icons.book_outlined)),
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa el curso' : null,
                        ),
                        if (!_editando && _curso.text.isNotEmpty && !_cursoManual)
                          Padding(
                            padding: const EdgeInsets.only(top: 6, left: 4),
                            child: Text(
                              'Sugerido por tu horario (puedes cambiarlo)',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: TemaApp.textoSecundario),
                            ),
                          ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<TipoActividad>(
                          initialValue: _tipo,
                          decoration: const InputDecoration(labelText: 'Tipo', prefixIcon: Icon(Icons.category_outlined)),
                          items: const [
                            DropdownMenuItem(value: TipoActividad.tarea, child: Text('Tarea')),
                            DropdownMenuItem(value: TipoActividad.evaluacion, child: Text('Evaluación')),
                            DropdownMenuItem(value: TipoActividad.actividad, child: Text('Actividad')),
                          ],
                          onChanged: (v) => setState(() => _tipo = v ?? _tipo),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: _pickFecha,
                                borderRadius: BorderRadius.circular(14),
                                child: InputDecorator(
                                  decoration: const InputDecoration(labelText: 'Fecha entrega', prefixIcon: Icon(Icons.calendar_today_outlined)),
                                  child: Text(_fmtFecha(_fecha)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: _pickHora,
                                borderRadius: BorderRadius.circular(14),
                                child: InputDecorator(
                                  decoration: const InputDecoration(labelText: 'Hora', prefixIcon: Icon(Icons.access_time)),
                                  child: Text(_fmtHora(_hora)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _descripcion,
                          maxLines: 3,
                          decoration: const InputDecoration(labelText: 'Descripción (opcional)', alignLabelWithHint: true, prefixIcon: Icon(Icons.notes_outlined)),
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: guardando ? null : _guardar,
                          child: guardando
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                              : Text(_editando ? 'Guardar cambios' : 'Registrar actividad'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(onPressed: guardando ? null : () => context.pop(), child: const Text('Cancelar')),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
