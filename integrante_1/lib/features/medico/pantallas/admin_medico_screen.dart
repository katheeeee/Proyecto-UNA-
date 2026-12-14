import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/tema.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/medico.dart';
import '../providers/medico_provider.dart';
import '../repositorios/repositorio_medico.dart';

const _dias = <int, String>{
  1: 'Lunes',
  2: 'Martes',
  3: 'Miércoles',
  4: 'Jueves',
  5: 'Viernes',
  6: 'Sábado',
  7: 'Domingo',
};

const _iconos = <String, String>{
  'medical_services': 'Medicina general',
  'dentistry': 'Odontología',
  'psychology': 'Psicología',
  'healing': 'Enfermería',
  'biotech': 'Laboratorio',
  'local_pharmacy': 'Farmacia',
};

typedef _DatosEspecialidad = ({
  String nombre,
  String descripcion,
  String icono,
  int orden,
});

typedef _DatosHorario = ({
  int diaSemana,
  TimeOfDay inicio,
  TimeOfDay fin,
  int? especialidadId,
});

String _hhmm(TimeOfDay hora) =>
    '${hora.hour.toString().padLeft(2, '0')}:'
    '${hora.minute.toString().padLeft(2, '0')}';

class AdminMedicoScreen extends StatefulWidget {
  const AdminMedicoScreen({super.key});

  @override
  State<AdminMedicoScreen> createState() => _AdminMedicoScreenState();
}

class _AdminMedicoScreenState extends State<AdminMedicoScreen> {
  RespuestaMedico? _datos;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _cargar();
    });
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final datos = await context
          .read<RepositorioMedico>()
          .obtenerServicioMedico();
      if (!mounted) return;
      setState(() {
        _datos = datos;
        _cargando = false;
      });
    } on ExcepcionAuth catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.mensaje;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar la información médica.';
        _cargando = false;
      });
    }
  }

  void _msg(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _recargarPublico() async {
    await context.read<MedicoProvider>().cargar();
  }

  Future<void> _guardarEspecialidad(EspecialidadMedica? actual) async {
    final datos = await showDialog<_DatosEspecialidad>(
      context: context,
      builder: (_) => _DialogoEspecialidad(actual: actual),
    );
    if (datos == null || !mounted) return;
    final repo = context.read<RepositorioMedico>();
    try {
      if (actual == null) {
        await repo.crearEspecialidad(
          nombre: datos.nombre,
          descripcion: datos.descripcion,
          icono: datos.icono,
          orden: datos.orden,
        );
      } else {
        await repo.actualizarEspecialidad(
          actual.id!,
          nombre: datos.nombre,
          descripcion: datos.descripcion,
          icono: datos.icono,
          orden: datos.orden,
        );
      }
      await _cargar();
      await _recargarPublico();
      if (!mounted) return;
      _msg(
        actual == null ? 'Especialidad agregada.' : 'Especialidad actualizada.',
      );
    } on ExcepcionAuth catch (e) {
      _msg(e.mensaje);
    } catch (_) {
      _msg('No se pudo guardar la especialidad.');
    }
  }

  Future<void> _eliminarEspecialidad(EspecialidadMedica especialidad) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar especialidad'),
        content: Text(
          '¿Seguro que deseas eliminar ${especialidad.nombre}? También se eliminarán sus horarios.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    try {
      await context.read<RepositorioMedico>().eliminarEspecialidad(
        especialidad.id!,
      );
      await _cargar();
      await _recargarPublico();
      if (!mounted) return;
      _msg('Especialidad eliminada.');
    } on ExcepcionAuth catch (e) {
      _msg(e.mensaje);
    } catch (_) {
      _msg('No se pudo eliminar la especialidad.');
    }
  }

  Future<void> _agregarHorario() async {
    final datos = await showDialog<_DatosHorario>(
      context: context,
      builder: (_) =>
          _DialogoHorario(especialidades: _datos?.especialidades ?? const []),
    );
    if (datos == null || !mounted) return;
    try {
      await context.read<RepositorioMedico>().crearHorario(
        diaSemana: datos.diaSemana,
        horaInicio: _hhmm(datos.inicio),
        horaFin: _hhmm(datos.fin),
        especialidadId: datos.especialidadId,
      );
      await _cargar();
      await _recargarPublico();
      if (!mounted) return;
      _msg('Horario agregado.');
    } on ExcepcionAuth catch (e) {
      _msg(e.mensaje);
    } catch (_) {
      _msg('No se pudo agregar el horario.');
    }
  }

  Future<void> _eliminarHorario(HorarioAtencionMedica horario) async {
    if (horario.id == null) return;
    try {
      await context.read<RepositorioMedico>().eliminarHorario(horario.id!);
      await _cargar();
      await _recargarPublico();
      if (!mounted) return;
      _msg('Horario eliminado.');
    } on ExcepcionAuth catch (e) {
      _msg(e.mensaje);
    } catch (_) {
      _msg('No se pudo eliminar el horario.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Administrar servicio médico'),
          actions: [
            IconButton(
              onPressed: _cargando ? null : _cargar,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Servicio'),
              Tab(text: 'Especialidades'),
              Tab(text: 'Horarios'),
            ],
          ),
        ),
        body: _cuerpo(),
      ),
    );
  }

  Widget _cuerpo() {
    if (_cargando && _datos == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _datos == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _cargar,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    final datos = _datos;
    if (datos == null || datos.servicio == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No hay información médica registrada para editar.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return TabBarView(
      children: [
        _TabServicio(
          servicio: datos.servicio!,
          onRefrescar: _cargar,
          onGuardado: () async {
            await _cargar();
            await _recargarPublico();
            if (mounted) _msg('Datos del servicio actualizados.');
          },
        ),
        _TabEspecialidades(
          especialidades: datos.especialidades,
          onEditar: _guardarEspecialidad,
          onEliminar: _eliminarEspecialidad,
          onRefrescar: _cargar,
        ),
        _TabHorarios(
          datos: datos,
          onAgregar: _agregarHorario,
          onEliminar: _eliminarHorario,
          onRefrescar: _cargar,
        ),
      ],
    );
  }
}

class _TabServicio extends StatefulWidget {
  const _TabServicio({
    required this.servicio,
    required this.onGuardado,
    required this.onRefrescar,
  });

  final ServicioMedicoInfo servicio;
  final Future<void> Function() onGuardado;
  final Future<void> Function() onRefrescar;

  @override
  State<_TabServicio> createState() => _TabServicioState();
}

class _TabServicioState extends State<_TabServicio> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  late final TextEditingController _ubicacion;
  late final TextEditingController _correo;
  late final TextEditingController _telefono;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _nombre = TextEditingController(text: widget.servicio.nombre);
    _ubicacion = TextEditingController(text: widget.servicio.ubicacion);
    _correo = TextEditingController(text: widget.servicio.correo);
    _telefono = TextEditingController(text: widget.servicio.telefono);
  }

  @override
  void didUpdateWidget(covariant _TabServicio oldWidget) {
    super.didUpdateWidget(oldWidget);
    final anterior = oldWidget.servicio;
    final actual = widget.servicio;
    if (anterior.nombre != actual.nombre) _nombre.text = actual.nombre;
    if (anterior.ubicacion != actual.ubicacion) {
      _ubicacion.text = actual.ubicacion;
    }
    if (anterior.correo != actual.correo) _correo.text = actual.correo;
    if (anterior.telefono != actual.telefono) {
      _telefono.text = actual.telefono;
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _ubicacion.dispose();
    _correo.dispose();
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await context.read<RepositorioMedico>().actualizarServicio(
        nombre: _nombre.text.trim(),
        ubicacion: _ubicacion.text.trim(),
        correo: _correo.text.trim(),
        telefono: _telefono.text.trim(),
      );
      await widget.onGuardado();
    } on ExcepcionAuth catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.mensaje)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('No se pudo guardar el servicio.')),
          );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: widget.onRefrescar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          const Text(
            'Actualiza los datos que ven los estudiantes en la pantalla del servicio médico.',
            style: TextStyle(color: TemaApp.textoSecundario, height: 1.4),
          ),
          const SizedBox(height: 20),
          Form(
            key: _form,
            child: Column(
              children: [
                TextFormField(
                  controller: _nombre,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del servicio',
                    prefixIcon: Icon(Icons.local_hospital_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ingresa el nombre'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _ubicacion,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Ubicación',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ingresa la ubicación'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo de contacto',
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _telefono,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Teléfono',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _guardando ? null : _guardar,
                  icon: _guardando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_guardando ? 'Guardando...' : 'Guardar cambios'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabEspecialidades extends StatelessWidget {
  const _TabEspecialidades({
    required this.especialidades,
    required this.onEditar,
    required this.onEliminar,
    required this.onRefrescar,
  });

  final List<EspecialidadMedica> especialidades;
  final Future<void> Function(EspecialidadMedica?) onEditar;
  final Future<void> Function(EspecialidadMedica) onEliminar;
  final Future<void> Function() onRefrescar;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefrescar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          FilledButton.icon(
            onPressed: () => onEditar(null),
            icon: const Icon(Icons.add),
            label: const Text('Agregar especialidad'),
          ),
          const SizedBox(height: 12),
          if (especialidades.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No hay especialidades registradas.',
                textAlign: TextAlign.center,
                style: TextStyle(color: TemaApp.textoSecundario),
              ),
            )
          else
            for (final e in especialidades)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: TemaApp.azulClaro,
                    child: const Icon(
                      Icons.medical_services_outlined,
                      color: TemaApp.azulInstitucional,
                    ),
                  ),
                  title: Text(e.nombre),
                  subtitle: Text(
                    [
                      if (e.descripcion.isNotEmpty) e.descripcion,
                      '${e.horarios.length} horario(s)',
                    ].join(' · '),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Editar',
                        onPressed: () => onEditar(e),
                        icon: const Icon(Icons.edit_outlined, size: 20),
                      ),
                      IconButton(
                        tooltip: 'Eliminar',
                        onPressed: () => onEliminar(e),
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _TabHorarios extends StatelessWidget {
  const _TabHorarios({
    required this.datos,
    required this.onAgregar,
    required this.onEliminar,
    required this.onRefrescar,
  });

  final RespuestaMedico datos;
  final Future<void> Function() onAgregar;
  final Future<void> Function(HorarioAtencionMedica) onEliminar;
  final Future<void> Function() onRefrescar;

  @override
  Widget build(BuildContext context) {
    final registros = <({HorarioAtencionMedica horario, String grupo})>[
      for (final h in datos.horarios) (horario: h, grupo: 'General'),
      for (final e in datos.especialidades)
        for (final h in e.horarios) (horario: h, grupo: e.nombre),
    ];
    return RefreshIndicator(
      onRefresh: onRefrescar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          FilledButton.icon(
            onPressed: onAgregar,
            icon: const Icon(Icons.add),
            label: const Text('Agregar horario'),
          ),
          const SizedBox(height: 12),
          if (registros.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No hay horarios registrados.',
                textAlign: TextAlign.center,
                style: TextStyle(color: TemaApp.textoSecundario),
              ),
            )
          else
            for (final r in registros)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.schedule_outlined),
                  title: Text(
                    '${r.horario.diaNombre.isEmpty ? _dias[r.horario.diaSemana] ?? '' : r.horario.diaNombre} · ${_bonito(r.horario.horaInicio)} a ${_bonito(r.horario.horaFin)}',
                  ),
                  subtitle: Text(r.grupo),
                  trailing: IconButton(
                    tooltip: 'Eliminar',
                    onPressed: () => onEliminar(r.horario),
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: Colors.red,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  static String _bonito(String hora) {
    final partes = hora.split(':');
    if (partes.length < 2) return hora;
    final h = int.tryParse(partes.first);
    final m = int.tryParse(partes[1]);
    if (h == null || m == null) return hora;
    final sufijo = h < 12 ? 'a. m.' : 'p. m.';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${m.toString().padLeft(2, '0')} $sufijo';
  }
}

class _DialogoEspecialidad extends StatefulWidget {
  const _DialogoEspecialidad({this.actual});

  final EspecialidadMedica? actual;

  @override
  State<_DialogoEspecialidad> createState() => _DialogoEspecialidadState();
}

class _DialogoEspecialidadState extends State<_DialogoEspecialidad> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  late final TextEditingController _descripcion;
  late final TextEditingController _orden;
  late String _icono;

  @override
  void initState() {
    super.initState();
    final actual = widget.actual;
    _nombre = TextEditingController(text: actual?.nombre ?? '');
    _descripcion = TextEditingController(text: actual?.descripcion ?? '');
    _orden = TextEditingController(text: '${actual?.orden ?? 0}');
    _icono = actual?.icono ?? 'medical_services';
    if (!_iconos.containsKey(_icono)) _icono = 'medical_services';
  }

  @override
  void dispose() {
    _nombre.dispose();
    _descripcion.dispose();
    _orden.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop<_DatosEspecialidad>(context, (
      nombre: _nombre.text.trim(),
      descripcion: _descripcion.text.trim(),
      icono: _icono,
      orden: int.tryParse(_orden.text.trim()) ?? 0,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.actual == null ? 'Nueva especialidad' : 'Editar especialidad',
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nombre,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nombre'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ingresa el nombre'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descripcion,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Descripción'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _icono,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Icono'),
                  items: [
                    for (final e in _iconos.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) =>
                      setState(() => _icono = v ?? 'medical_services'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _orden,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Orden'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }
}

class _DialogoHorario extends StatefulWidget {
  const _DialogoHorario({required this.especialidades});

  final List<EspecialidadMedica> especialidades;

  @override
  State<_DialogoHorario> createState() => _DialogoHorarioState();
}

class _DialogoHorarioState extends State<_DialogoHorario> {
  int _dia = 1;
  TimeOfDay _inicio = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _fin = const TimeOfDay(hour: 18, minute: 0);
  int? _especialidadId;
  String? _error;

  Future<void> _elegirHora(bool inicio) async {
    final elegida = await showTimePicker(
      context: context,
      initialTime: inicio ? _inicio : _fin,
    );
    if (elegida == null || !mounted) return;
    setState(() {
      _error = null;
      if (inicio) {
        _inicio = elegida;
      } else {
        _fin = elegida;
      }
    });
  }

  void _guardar() {
    final inicio = _inicio.hour * 60 + _inicio.minute;
    final fin = _fin.hour * 60 + _fin.minute;
    if (fin <= inicio) {
      setState(() {
        _error = 'La hora de fin debe ser mayor que la hora de inicio.';
      });
      return;
    }
    Navigator.pop<_DatosHorario>(context, (
      diaSemana: _dia,
      inicio: _inicio,
      fin: _fin,
      especialidadId: _especialidadId,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuevo horario'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              initialValue: _dia,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Día'),
              items: [
                for (final e in _dias.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _dia = v ?? 1),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('Hora de inicio'),
              trailing: TextButton(
                onPressed: () => _elegirHora(true),
                child: Text(_hhmm(_inicio)),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('Hora de fin'),
              trailing: TextButton(
                onPressed: () => _elegirHora(false),
                child: Text(_hhmm(_fin)),
              ),
            ),
            if (_error != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: _especialidadId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Aplica a',
                helperText: 'General aplica a todo el servicio.',
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('General'),
                ),
                for (final e in widget.especialidades)
                  DropdownMenuItem<int?>(value: e.id, child: Text(e.nombre)),
              ],
              onChanged: (v) => setState(() => _especialidadId = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }
}
