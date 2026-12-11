import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../../inicio/providers/inicio_provider.dart';
import '../modelos/bloque_detectado.dart';
import '../providers/horario_provider.dart';

class HorarioRevisionScreen extends StatefulWidget {
  const HorarioRevisionScreen({super.key});

  @override
  State<HorarioRevisionScreen> createState() => _HorarioRevisionScreenState();
}

class _HorarioRevisionScreenState extends State<HorarioRevisionScreen> {
  static const List<String> _dias = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  String _diaMostrar(String dia) {
    final d = dia.trim().toLowerCase();
    for (final nombre in _dias) {
      if (nombre.toLowerCase() == d) return nombre;
    }
    if (d == 'miercoles') return 'Miércoles';
    if (d == 'sabado') return 'Sábado';
    return dia.isEmpty ? 'Lunes' : dia[0].toUpperCase() + dia.substring(1);
  }

  TimeOfDay _parseHora(String valor) {
    final partes = valor.split(':');
    if (partes.length < 2) return const TimeOfDay(hour: 7, minute: 0);
    return TimeOfDay(
      hour: int.tryParse(partes[0]) ?? 7,
      minute: int.tryParse(partes[1]) ?? 0,
    );
  }

  int _minutos(TimeOfDay t) => t.hour * 60 + t.minute;

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _editarBloque(int index, BloqueDetectado bloque) async {
    final resultado = await showModalBottomSheet<BloqueDetectado>(
      context: context,
      isScrollControlled: true,
      backgroundColor: TemaApp.blanco,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _EditorBloqueSheet(bloque: bloque, dias: _dias),
    );
    if (resultado == null || !mounted) return;
    context.read<HorarioProvider>().actualizarBloqueDetectado(index, resultado);
  }

  Future<void> _agregar() async {
    final nuevo = BloqueDetectado(
      curso: '',
      dia: 'Lunes',
      horaInicio: '07:00',
      horaFin: '09:00',
      confianza: 'alta',
    );
    final resultado = await showModalBottomSheet<BloqueDetectado>(
      context: context,
      isScrollControlled: true,
      backgroundColor: TemaApp.blanco,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) =>
          _EditorBloqueSheet(bloque: nuevo, dias: _dias, esNuevo: true),
    );
    if (resultado == null || !mounted) return;
    context.read<HorarioProvider>().agregarBloqueDetectado(resultado);
  }

  Future<void> _guardar() async {
    final provider = context.read<HorarioProvider>();
    final bloques = provider.bloquesDetectados;
    if (bloques.isEmpty) {
      _mensaje('Agrega al menos un bloque antes de guardar.');
      return;
    }
    for (final b in bloques) {
      if (b.curso.trim().isEmpty) {
        _mensaje('Hay un bloque sin nombre de curso. Revisa la lista.');
        return;
      }
      final ini = _parseHora(b.horaInicio);
      final fin = _parseHora(b.horaFin);
      if (_minutos(fin) <= _minutos(ini)) {
        _mensaje(
          'Revisa las horas de "${b.curso}": la hora de fin debe ser posterior al inicio.',
        );
        return;
      }
      if (b.dia.trim().isEmpty) {
        _mensaje('Hay un bloque sin día. Revisa la lista.');
        return;
      }
    }
    final ok = await provider.guardarDetectados();
    if (!mounted) return;
    if (ok) {
      context.read<InicioProvider>().cargar();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Horario guardado.')));
      context.go(RutasApp.inicio);
    } else {
      _mensaje(provider.error ?? 'No se pudo guardar el horario.');
    }
  }

  Color _colorConfianza(String confianza) {
    switch (confianza.toLowerCase()) {
      case 'baja':
        return const Color(0xFFF6D7A8);
      case 'media':
        return const Color(0xFFFBECC8);
      default:
        return const Color(0xFFE6F3F1);
    }
  }

  Color _bordeConfianza(String confianza) {
    switch (confianza.toLowerCase()) {
      case 'baja':
        return const Color(0xFFE3A94A);
      case 'media':
        return const Color(0xFFE6D38A);
      default:
        return TemaApp.bordeSuave;
    }
  }

  String _etiquetaConfianza(String confianza) {
    switch (confianza.toLowerCase()) {
      case 'baja':
        return 'Revisar';
      case 'media':
        return 'Verificar';
      default:
        return 'OK';
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HorarioProvider>();
    final bloques = provider.bloquesDetectados;
    final advertencias = provider.advertenciasAnalisis;
    final guardando = provider.guardando;
    return Scaffold(
      backgroundColor: TemaApp.fondoMenta,
      appBar: AppBar(
        backgroundColor: TemaApp.fondoMenta,
        elevation: 0,
        foregroundColor: TemaApp.verdeOscuro,
        title: const Text('Revisar horario'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: guardando ? null : _agregar,
        backgroundColor: TemaApp.verdeOscuro,
        foregroundColor: TemaApp.crema,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                children: [
                  Text(
                    'Revisa los bloques detectados',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: TemaApp.verdeOscuro,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Corrige cualquier dato antes de guardar. Los bloques marcados como "Revisar" necesitan tu confirmación.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: TemaApp.textoSecundario, height: 1.4),
                  ),
                  if (advertencias.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E6),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFEEDC9A)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Advertencias',
                            style: TextStyle(
                              color: TemaApp.verdeOscuro,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final a in advertencias)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '• $a',
                                style: const TextStyle(
                                  color: TemaApp.textoPrincipal,
                                  height: 1.35,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (bloques.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: TemaApp.blanco,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: TemaApp.bordeSuave),
                      ),
                      child: const Text(
                        'No hay bloques. Puedes agregar uno manualmente.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: TemaApp.textoSecundario),
                      ),
                    ),
                  for (var i = 0; i < bloques.length; i++) ...[
                    _TarjetaBloque(
                      bloque: bloques[i],
                      dia: _diaMostrar(bloques[i].dia),
                      colorFondo: _colorConfianza(bloques[i].confianza),
                      colorBorde: _bordeConfianza(bloques[i].confianza),
                      etiqueta: _etiquetaConfianza(bloques[i].confianza),
                      onEditar: () => _editarBloque(i, bloques[i].copia()),
                      onEliminar: () => context
                          .read<HorarioProvider>()
                          .eliminarBloqueDetectado(i),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(
                color: TemaApp.fondoMenta,
                border: Border(
                  top: BorderSide(
                    color: TemaApp.bordeSuave.withValues(alpha: 0.6),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: guardando ? null : _guardar,
                    child: guardando
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: TemaApp.crema,
                            ),
                          )
                        : const Text('Guardar horario'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: guardando
                        ? null
                        : () => context.push(RutasApp.horarioNuevo),
                    child: const Text('Registrar manualmente'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaBloque extends StatelessWidget {
  const _TarjetaBloque({
    required this.bloque,
    required this.dia,
    required this.colorFondo,
    required this.colorBorde,
    required this.etiqueta,
    required this.onEditar,
    required this.onEliminar,
  });

  final BloqueDetectado bloque;
  final String dia;
  final Color colorFondo;
  final Color colorBorde;
  final String etiqueta;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    final detalle = [
      dia,
      '${bloque.horaInicio} - ${bloque.horaFin}',
      if ((bloque.aula ?? '').trim().isNotEmpty) bloque.aula!.trim(),
      if ((bloque.grupo ?? '').trim().isNotEmpty)
        'Grupo ${bloque.grupo!.trim()}',
    ].join(' · ');
    return Material(
      color: colorFondo,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorBorde),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          bloque.curso.isEmpty ? 'Sin nombre' : bloque.curso,
                          style: const TextStyle(
                            color: TemaApp.verdeOscuro,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: TemaApp.blanco.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          etiqueta,
                          style: const TextStyle(
                            color: TemaApp.verdeOscuro,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detalle,
                    style: const TextStyle(
                      color: TemaApp.textoPrincipal,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                  if ((bloque.codigo ?? '').trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        bloque.codigo!.trim(),
                        style: const TextStyle(
                          color: TemaApp.textoSecundario,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              onPressed: onEditar,
              icon: const Icon(Icons.edit_outlined, color: TemaApp.verdeOscuro),
              tooltip: 'Editar',
            ),
            IconButton(
              onPressed: onEliminar,
              icon: const Icon(Icons.delete_outline, color: Color(0xFF8B2E2E)),
              tooltip: 'Eliminar',
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorBloqueSheet extends StatefulWidget {
  const _EditorBloqueSheet({
    required this.bloque,
    required this.dias,
    this.esNuevo = false,
  });
  final BloqueDetectado bloque;
  final List<String> dias;
  final bool esNuevo;

  @override
  State<_EditorBloqueSheet> createState() => _EditorBloqueSheetState();
}

class _EditorBloqueSheetState extends State<_EditorBloqueSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _curso;
  late final TextEditingController _grupo;
  late final TextEditingController _aula;
  late String _dia;
  late TimeOfDay _inicio;
  late TimeOfDay _fin;

  @override
  void initState() {
    super.initState();
    final b = widget.bloque;
    _curso = TextEditingController(text: b.curso);
    _grupo = TextEditingController(text: b.grupo ?? '');
    _aula = TextEditingController(text: b.aula ?? '');
    _dia = _normalizarDia(b.dia);
    _inicio = _parse(b.horaInicio);
    _fin = _parse(b.horaFin);
  }

  String _normalizarDia(String dia) {
    final d = dia.trim().toLowerCase();
    for (final n in widget.dias) {
      if (n.toLowerCase() == d) return n;
    }
    if (d == 'miercoles') return 'Miércoles';
    if (d == 'sabado') return 'Sábado';
    return widget.dias.first;
  }

  TimeOfDay _parse(String v) {
    final p = v.split(':');
    if (p.length < 2) return const TimeOfDay(hour: 7, minute: 0);
    return TimeOfDay(
      hour: int.tryParse(p[0]) ?? 7,
      minute: int.tryParse(p[1]) ?? 0,
    );
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  int _min(TimeOfDay t) => t.hour * 60 + t.minute;

  @override
  void dispose() {
    _curso.dispose();
    _grupo.dispose();
    _aula.dispose();
    super.dispose();
  }

  Future<void> _pickInicio() async {
    final v = await showTimePicker(context: context, initialTime: _inicio);
    if (v != null) setState(() => _inicio = v);
  }

  Future<void> _pickFin() async {
    final v = await showTimePicker(context: context, initialTime: _fin);
    if (v != null) setState(() => _fin = v);
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;
    if (_min(_fin) <= _min(_inicio)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'La hora de fin debe ser posterior a la hora de inicio.',
            ),
          ),
        );
      return;
    }
    final b = widget.bloque;
    Navigator.of(context).pop(
      BloqueDetectado(
        curso: _curso.text.trim(),
        codigo: b.codigo,
        grupo: _grupo.text.trim().isEmpty ? null : _grupo.text.trim(),
        dia: _dia,
        horaInicio: _fmt(_inicio),
        horaFin: _fmt(_fin),
        aula: _aula.text.trim().isEmpty ? null : _aula.text.trim(),
        confianza: 'alta',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: TemaApp.bordeSuave,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.esNuevo ? 'Agregar bloque' : 'Editar bloque',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: TemaApp.verdeOscuro,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _curso,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Curso',
                  prefixIcon: Icon(Icons.book_outlined),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Ingresa el curso' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _grupo,
                decoration: const InputDecoration(
                  labelText: 'Grupo (opcional)',
                  prefixIcon: Icon(Icons.group_outlined),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _dia,
                decoration: const InputDecoration(
                  labelText: 'Día',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
                items: widget.dias
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (v) => setState(() => _dia = v ?? _dia),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickInicio,
                      borderRadius: BorderRadius.circular(14),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Hora inicio',
                          prefixIcon: Icon(Icons.access_time),
                        ),
                        child: Text(_fmt(_inicio)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: _pickFin,
                      borderRadius: BorderRadius.circular(14),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Hora fin',
                          prefixIcon: Icon(Icons.access_time),
                        ),
                        child: Text(_fmt(_fin)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _aula,
                decoration: const InputDecoration(
                  labelText: 'Aula (opcional)',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: _guardar, child: const Text('Listo')),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
