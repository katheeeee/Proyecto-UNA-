import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/tema.dart';
import '../modelos/bloque_horario.dart';
import '../providers/horario_provider.dart';

class ClaseFormScreen extends StatefulWidget {
  const ClaseFormScreen({super.key, this.bloque});

  final BloqueHorario? bloque;

  @override
  State<ClaseFormScreen> createState() => _ClaseFormScreenState();
}

class _ClaseFormScreenState extends State<ClaseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _curso;
  late final TextEditingController _aula;
  late final TextEditingController _docente;
  late String _dia;
  late TimeOfDay _inicio;
  late TimeOfDay _fin;

  bool get _editando => widget.bloque != null;

  @override
  void initState() {
    super.initState();
    final b = widget.bloque;
    _curso = TextEditingController(text: b?.curso ?? '');
    _aula = TextEditingController(text: b?.aula ?? '');
    _docente = TextEditingController(text: b?.docente ?? '');
    _dia = b?.dia ?? HorarioProvider.dias[DateTime.now().weekday - 1];
    _inicio = _parseHora(b?.horaInicio) ?? const TimeOfDay(hour: 7, minute: 0);
    _fin = _parseHora(b?.horaFin) ?? const TimeOfDay(hour: 9, minute: 0);
  }

  @override
  void dispose() {
    _curso.dispose();
    _aula.dispose();
    _docente.dispose();
    super.dispose();
  }

  TimeOfDay? _parseHora(String? valor) {
    if (valor == null || valor.isEmpty) return null;
    final partes = valor.split(':');
    if (partes.length < 2) return null;
    final h = int.tryParse(partes[0]);
    final m = int.tryParse(partes[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  int _minutos(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pickInicio() async {
    final v = await showTimePicker(context: context, initialTime: _inicio);
    if (v != null) setState(() => _inicio = v);
  }

  Future<void> _pickFin() async {
    final v = await showTimePicker(context: context, initialTime: _fin);
    if (v != null) setState(() => _fin = v);
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_minutos(_fin) <= _minutos(_inicio)) {
      _mensaje('La hora de fin debe ser posterior a la hora de inicio.');
      return;
    }
    final provider = context.read<HorarioProvider>();
    final ok = await provider.guardar(
      id: widget.bloque?.id,
      curso: _curso.text,
      aula: _aula.text,
      docente: _docente.text,
      dia: _dia,
      horaInicio: _fmt(_inicio),
      horaFin: _fmt(_fin),
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_editando ? 'Clase actualizada.' : 'Clase agregada.')));
      context.pop();
    } else {
      _mensaje(provider.error ?? 'No se pudo guardar la clase.');
    }
  }

  void _mensaje(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    final guardando = context.watch<HorarioProvider>().guardando;
    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar clase' : 'Agregar clase')),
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
                        Text('Datos de la clase',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text('Completa la información del bloque de horario.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: TemaApp.textoSecundario)),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _curso,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'Curso', prefixIcon: Icon(Icons.book_outlined)),
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa el curso' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _aula,
                          decoration: const InputDecoration(labelText: 'Aula (opcional)', prefixIcon: Icon(Icons.location_on_outlined)),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _docente,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'Docente (opcional)', prefixIcon: Icon(Icons.person_outline)),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: _dia,
                          decoration: const InputDecoration(labelText: 'Día', prefixIcon: Icon(Icons.calendar_today_outlined)),
                          items: HorarioProvider.dias
                              .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                              .toList(),
                          onChanged: (v) => setState(() => _dia = v ?? _dia),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _SelectorHora(
                                etiqueta: 'Hora inicio',
                                valor: _fmt(_inicio),
                                onTap: _pickInicio,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _SelectorHora(
                                etiqueta: 'Hora fin',
                                valor: _fmt(_fin),
                                onTap: _pickFin,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: guardando ? null : _guardar,
                          child: guardando
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                              : Text(_editando ? 'Guardar cambios' : 'Agregar clase'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: guardando ? null : () => context.pop(),
                          child: const Text('Cancelar'),
                        ),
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

class _SelectorHora extends StatelessWidget {
  const _SelectorHora({required this.etiqueta, required this.valor, required this.onTap});

  final String etiqueta;
  final String valor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: etiqueta,
          prefixIcon: const Icon(Icons.access_time),
        ),
        child: Text(valor),
      ),
    );
  }
}
