import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/notificaciones/notificaciones_service.dart';
import '../../../core/notificaciones/preferencias_notificaciones.dart';
import '../../../core/tema.dart';
import '../modelos/recordatorio_medico.dart';
import '../servicios/recordatorio_medico_service.dart';

class RecordatoriosSaludScreen extends StatefulWidget {
  const RecordatoriosSaludScreen({super.key, required this.servicio, required this.nombreServicio});

  final String servicio; // 'medico' | 'social'
  final String nombreServicio;

  @override
  State<RecordatoriosSaludScreen> createState() => _RecordatoriosSaludScreenState();
}

class _RecordatoriosSaludScreenState extends State<RecordatoriosSaludScreen> {
  late final RecordatorioMedicoService _service;
  bool _cargando = true;
  List<RecordatorioMedico> _items = const [];

  @override
  void initState() {
    super.initState();
    final notificaciones = context.read<NotificacionesService?>();
    _service = RecordatorioMedicoService(
      notificaciones: notificaciones ?? NotificacionesService(),
      preferencias: context.read<PreferenciasNotificaciones>(),
    );
    _cargar();
  }

  Future<void> _cargar() async {
    final items = await _service.listar(servicio: widget.servicio);
    if (!mounted) return;
    setState(() {
      _items = items;
      _cargando = false;
    });
  }

  Future<void> _nuevo() async {
    final creado = await showModalBottomSheet<RecordatorioMedico>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FormularioRecordatorio(servicio: widget.servicio, nombreServicio: widget.nombreServicio),
    );
    if (creado == null) return;
    await _service.guardar(creado);
    await _cargar();
  }

  Future<void> _editar(RecordatorioMedico item) async {
    final editado = await showModalBottomSheet<RecordatorioMedico>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FormularioRecordatorio(servicio: widget.servicio, nombreServicio: widget.nombreServicio, inicial: item),
    );
    if (editado == null) return;
    await _service.guardar(editado);
    await _cargar();
  }

  Future<void> _eliminar(RecordatorioMedico item) async {
    await _service.eliminar(item.id);
    await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Recordatorios - ${widget.nombreServicio}')),
      floatingActionButton: FloatingActionButton(onPressed: _nuevo, child: const Icon(Icons.add)),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      widget.servicio == 'medico'
                          ? 'Horario de atención: lunes a viernes, 08:00 a 18:00. Recibirás aviso 5 minutos antes y a la hora.'
                          : 'Horario de atención: lunes a viernes, 07:30 a 14:30. Recibirás aviso 5 minutos antes y a la hora.',
                      style: const TextStyle(color: TemaApp.textoSecundario),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_items.isEmpty)
                  const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No tienes recordatorios.')))
                else
                  for (final item in _items)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(item.tipo == 'puntual' ? 'Cita puntual' : 'Recordatorio semanal'),
                        subtitle: Text(_subtitulo(item)),
                        isThreeLine: item.nota.trim().isNotEmpty,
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

  String _subtitulo(RecordatorioMedico item) {
    final hh = item.hora.toString().padLeft(2, '0');
    final mm = item.minuto.toString().padLeft(2, '0');
    final hora = '$hh:$mm';
    String base;
    if (item.tipo == 'puntual') {
      final f = item.fechaHora;
      if (f == null) {
        base = 'Fecha no definida';
      } else {
        base = '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year} $hora';
      }
    } else {
      const dias = {1: 'Lunes', 2: 'Martes', 3: 'Miércoles', 4: 'Jueves', 5: 'Viernes', 6: 'Sábado', 7: 'Domingo'};
      base = '${dias[item.diaSemana] ?? 'Día'} · $hora';
    }
    final nota = item.nota.trim();
    return nota.isEmpty ? base : '$base\n$nota';
  }
}

class _FormularioRecordatorio extends StatefulWidget {
  const _FormularioRecordatorio({required this.servicio, required this.nombreServicio, this.inicial});
  final String servicio;
  final String nombreServicio;
  final RecordatorioMedico? inicial;

  @override
  State<_FormularioRecordatorio> createState() => _FormularioRecordatorioState();
}

class _FormularioRecordatorioState extends State<_FormularioRecordatorio> {
  late String _tipo;
  late DateTime _fecha;
  late int _diaSemana;
  late TimeOfDay _hora;
  late TextEditingController _nota;

  @override
  void initState() {
    super.initState();
    final i = widget.inicial;
    _tipo = i?.tipo ?? 'puntual';
    _fecha = i?.fechaHora ?? DateTime.now().add(const Duration(days: 1));
    _diaSemana = i?.diaSemana ?? DateTime.monday;
    _hora = TimeOfDay(hour: i?.hora ?? (widget.servicio == 'social' ? 8 : 8), minute: i?.minuto ?? 0);
    _nota = TextEditingController(text: i?.nota ?? '');
  }

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!RecordatorioMedicoService.horaValida(servicio: widget.servicio, hora: _hora.hour, minuto: _hora.minute, diaSemana: _tipo == 'semanal' ? _diaSemana : _fecha.weekday)) {
      final msg = widget.servicio == 'medico'
          ? 'Selecciona un horario válido: lunes a viernes, 08:00 a 18:00.'
          : 'Selecciona un horario válido: lunes a viernes, 07:30 a 14:30.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      return;
    }
    DateTime? fechaHora;
    if (_tipo == 'puntual') {
      fechaHora = DateTime(_fecha.year, _fecha.month, _fecha.day, _hora.hour, _hora.minute);
      if (!fechaHora.isAfter(DateTime.now())) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Elige una fecha y hora futura.')));
        return;
      }
    }
    final id = widget.inicial?.id ?? DateTime.now().microsecondsSinceEpoch.toString();
    Navigator.of(context).pop(
      RecordatorioMedico(
        id: id,
        servicio: widget.servicio,
        tipo: _tipo,
        fechaHora: fechaHora,
        diaSemana: _tipo == 'semanal' ? _diaSemana : null,
        hora: _hora.hour,
        minuto: _hora.minute,
        nota: _nota.text.trim(),
        activo: widget.inicial?.activo ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rango = widget.servicio == 'medico' ? 'Lun-Vie 08:00 a 18:00' : 'Lun-Vie 07:30 a 14:30';
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 8, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.inicial == null ? 'Nuevo recordatorio' : 'Editar recordatorio', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(widget.nombreServicio, style: const TextStyle(color: TemaApp.textoSecundario)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _tipo,
              decoration: const InputDecoration(labelText: 'Tipo'),
              items: const [
                DropdownMenuItem(value: 'puntual', child: Text('Cita puntual')),
                DropdownMenuItem(value: 'semanal', child: Text('Recordatorio semanal')),
              ],
              onChanged: (v) => setState(() => _tipo = v ?? 'puntual'),
            ),
            const SizedBox(height: 10),
            if (_tipo == 'puntual')
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Fecha'),
                subtitle: Text('${_fecha.day.toString().padLeft(2, '0')}/${_fecha.month.toString().padLeft(2, '0')}/${_fecha.year}'),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: () async {
                  final v = await showDatePicker(
                    context: context,
                    initialDate: _fecha,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (v != null) setState(() => _fecha = v);
                },
              )
            else
              DropdownButtonFormField<int>(
                initialValue: _diaSemana,
                decoration: const InputDecoration(labelText: 'Día'),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Lunes')),
                  DropdownMenuItem(value: 2, child: Text('Martes')),
                  DropdownMenuItem(value: 3, child: Text('Miércoles')),
                  DropdownMenuItem(value: 4, child: Text('Jueves')),
                  DropdownMenuItem(value: 5, child: Text('Viernes')),
                ],
                onChanged: (v) => setState(() => _diaSemana = v ?? 1),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Hora'),
              subtitle: Text('${_hora.hour.toString().padLeft(2, '0')}:${_hora.minute.toString().padLeft(2, '0')} · $rango'),
              trailing: const Icon(Icons.access_time),
              onTap: () async {
                final v = await showTimePicker(context: context, initialTime: _hora);
                if (v != null) setState(() => _hora = v);
              },
            ),
            TextField(
              controller: _nota,
              decoration: const InputDecoration(labelText: 'Nota (opcional)'),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _guardar, child: const Text('Guardar'))),
          ],
        ),
      ),
    );
  }
}
