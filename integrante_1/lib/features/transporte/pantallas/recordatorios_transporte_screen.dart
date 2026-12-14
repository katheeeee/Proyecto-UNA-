import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/tema.dart';
import '../datos/rutas_transporte.dart';
import '../modelos/recordatorio_transporte.dart';
import '../modelos/ruta_transporte.dart';
import '../servicios/recordatorio_transporte_service.dart';

class RecordatoriosTransporteScreen extends StatefulWidget {
  const RecordatoriosTransporteScreen({super.key});

  @override
  State<RecordatoriosTransporteScreen> createState() => _RecordatoriosTransporteScreenState();
}

class _RecordatoriosTransporteScreenState extends State<RecordatoriosTransporteScreen> {
  late final RecordatorioTransporteService _service;
  bool _cargando = true;
  List<RecordatorioTransporte> _items = const [];

  @override
  void initState() {
    super.initState();
    final notificaciones = context.read<NotificacionesService?>();
    _service = RecordatorioTransporteService(
      notificaciones: notificaciones ?? NotificacionesService(),
      preferencias: context.read(),
    );
    _cargar();
  }

  Future<void> _cargar() async {
    final items = await _service.listar();
    if (!mounted) return;
    setState(() {
      _items = items;
      _cargando = false;
    });
  }

  Future<void> _nuevo() async {
    final creado = await showModalBottomSheet<RecordatorioTransporte>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _FormularioRecordatorioTransporte(),
    );
    if (creado == null) return;
    await _service.guardar(creado);
    await _cargar();
  }

  Future<void> _editar(RecordatorioTransporte item) async {
    final editado = await showModalBottomSheet<RecordatorioTransporte>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FormularioRecordatorioTransporte(inicial: item),
    );
    if (editado == null) return;
    await _service.guardar(editado);
    await _cargar();
  }

  Future<void> _eliminar(RecordatorioTransporte item) async {
    await _service.eliminar(item.id);
    await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis recordatorios de bus')),
      floatingActionButton: FloatingActionButton(
        onPressed: _nuevo,
        child: const Icon(Icons.add),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'La hora es referencial; no es la ubicación en tiempo real del bus.',
                      style: TextStyle(color: TemaApp.textoSecundario),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_items.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No tienes recordatorios de transporte.'),
                    ),
                  )
                else
                  for (final item in _items)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(item.rutaNombre),
                        subtitle: Text(
                          '${item.paraderoNombre}\n${_diasTexto(item.dias)} · ${_horaTexto(item.hora, item.minuto)}',
                        ),
                        isThreeLine: true,
                        trailing: Switch(
                          value: item.activo,
                          onChanged: (v) async {
                            await _service.cambiarActivo(item.id, v);
                            await _cargar();
                          },
                        ),
                        onTap: () => _editar(item),
                        onLongPress: () => _eliminar(item),
                      ),
                    ),
              ],
            ),
    );
  }

  String _diasTexto(List<int> dias) {
    const nombres = {1: 'Lun', 2: 'Mar', 3: 'Mié', 4: 'Jue', 5: 'Vie', 6: 'Sáb', 7: 'Dom'};
    final ordenados = [...dias]..sort();
    return ordenados.map((d) => nombres[d] ?? '$d').join(', ');
  }

  String _horaTexto(int h, int m) {
    final hh = h.toString().padLeft(2, '0');
    final mm = m.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

class _FormularioRecordatorioTransporte extends StatefulWidget {
  const _FormularioRecordatorioTransporte({this.inicial});
  final RecordatorioTransporte? inicial;

  @override
  State<_FormularioRecordatorioTransporte> createState() => _FormularioRecordatorioTransporteState();
}

class _FormularioRecordatorioTransporteState extends State<_FormularioRecordatorioTransporte> {
  String? _rutaId;
  String? _paradero;
  late Set<int> _dias;
  late TimeOfDay _hora;

  @override
  void initState() {
    super.initState();
    final i = widget.inicial;
    _rutaId = i?.rutaId ?? rutasTransporte.first.id;
    _paradero = i?.paraderoNombre;
    _dias = {...(i?.dias ?? [1, 2, 3, 4, 5])};
    _hora = TimeOfDay(hour: i?.hora ?? 6, minute: i?.minuto ?? 30);
  }

  RutaTransporte get _ruta => rutasTransporte.firstWhere((r) => r.id == _rutaId, orElse: () => rutasTransporte.first);

  List<String> get _paraderos {
    final lista = _ruta.paraderos.map((p) => p.nombre).toList();
    if (lista.isEmpty) return ['Salida principal'];
    return lista;
  }

  (TimeOfDay, TimeOfDay) get _rangoRuta {
    if (_ruta.id == 'ruta_1') return (const TimeOfDay(hour: 6, minute: 30), const TimeOfDay(hour: 6, minute: 30));
    if (_ruta.id == 'ruta_2' || _ruta.id == 'ruta_3' || _ruta.id == 'ruta_4') {
      return (const TimeOfDay(hour: 6, minute: 30), const TimeOfDay(hour: 8, minute: 0));
    }
    return (const TimeOfDay(hour: 12, minute: 0), const TimeOfDay(hour: 14, minute: 0));
  }

  bool _horaEnRango(TimeOfDay h) {
    final r = _rangoRuta;
    final v = h.hour * 60 + h.minute;
    final i = r.$1.hour * 60 + r.$1.minute;
    final f = r.$2.hour * 60 + r.$2.minute;
    if (i == f) return v == i;
    return v >= i && v <= f;
  }

  void _guardar() {
    final ruta = _ruta;
    final paradero = _paradero ?? (_paraderos.isNotEmpty ? _paraderos.first : 'Salida principal');
    if (_dias.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona al menos un día.')));
      return;
    }
    if (!_horaEnRango(_hora)) {
      final r = _rangoRuta;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('La hora debe estar entre ${_fmt(r.$1)} y ${_fmt(r.$2)}.')));
      return;
    }
    final id = widget.inicial?.id ?? DateTime.now().microsecondsSinceEpoch.toString();
    Navigator.of(context).pop(
      RecordatorioTransporte(
        id: id,
        rutaId: ruta.id,
        rutaNombre: ruta.nombre,
        paraderoNombre: paradero,
        dias: _dias.toList()..sort(),
        hora: _hora.hour,
        minuto: _hora.minute,
        activo: widget.inicial?.activo ?? true,
      ),
    );
  }

  String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final ruta = _ruta;
    final paraderos = _paraderos;
    final valorParadero = paraderos.contains(_paradero) ? _paradero : paraderos.first;
    final rango = _rangoRuta;
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 8, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.inicial == null ? 'Nuevo recordatorio de bus' : 'Editar recordatorio', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: ruta.id,
              decoration: const InputDecoration(labelText: 'Ruta'),
              items: rutasTransporte.map((r) => DropdownMenuItem(value: r.id, child: Text(r.nombre))).toList(),
              onChanged: (v) => setState(() {
                _rutaId = v;
                _paradero = null;
              }),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: valorParadero,
              decoration: const InputDecoration(labelText: 'Paradero'),
              items: paraderos.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
              onChanged: (v) => setState(() => _paradero = v),
            ),
            const SizedBox(height: 10),
            const Text('Días'),
            Wrap(
              spacing: 6,
              children: [
                for (final e in const [(1,'L'),(2,'M'),(3,'M'),(4,'J'),(5,'V'),(6,'S'),(7,'D')])
                  FilterChip(
                    label: Text(e.$2),
                    selected: _dias.contains(e.$1),
                    onSelected: (v) => setState(() {
                      if (v) { _dias.add(e.$1); } else { _dias.remove(e.$1); }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Hora de salida'),
              subtitle: Text('${_fmt(_hora)} · Rango: ${_fmt(rango.$1)} a ${_fmt(rango.$2)}'),
              trailing: const Icon(Icons.access_time),
              onTap: () async {
                final v = await showTimePicker(context: context, initialTime: _hora);
                if (v != null) setState(() => _hora = v);
              },
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _guardar, child: const Text('Guardar')),
            ),
          ],
        ),
      ),
    );
  }
}
