import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/tema.dart';
import '../../auth/repositorios/excepcion_auth.dart';
import '../modelos/destino_interprovincial.dart';
import '../providers/transporte_provider.dart';
import '../repositorios/repositorio_transporte.dart';

typedef _DatosDestino = ({
  String provincia,
  String puntoSalida,
  String horarios,
  String descripcion,
  int orden,
  bool activo,
});

class AdminDestinosScreen extends StatefulWidget {
  const AdminDestinosScreen({super.key});

  @override
  State<AdminDestinosScreen> createState() => _AdminDestinosScreenState();
}

class _AdminDestinosScreenState extends State<AdminDestinosScreen> {
  List<DestinoInterprovincial> _destinos = const [];
  bool _cargando = true;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _cargar();
    });
  }

  Future<void> _cargar() async {
    final repo = context.read<RepositorioTransporte>();
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final respuesta = await repo.obtenerInterprovincial(todos: true);
      if (!mounted) return;
      setState(() {
        _destinos = respuesta.destinos;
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
        _error = 'No se pudieron cargar los destinos.';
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

  Future<void> _guardar(DestinoInterprovincial? destino) async {
    final datos = await showModalBottomSheet<_DatosDestino>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FormularioDestino(destino: destino),
    );
    if (datos == null || !mounted) return;
    final repo = context.read<RepositorioTransporte>();
    setState(() => _guardando = true);
    try {
      if (destino == null) {
        await repo.crearDestino(
          provincia: datos.provincia,
          puntoSalida: datos.puntoSalida,
          horarios: datos.horarios,
          descripcion: datos.descripcion,
          orden: datos.orden,
          activo: datos.activo,
        );
      } else {
        await repo.actualizarDestino(
          destino.id!,
          provincia: datos.provincia,
          puntoSalida: datos.puntoSalida,
          horarios: datos.horarios,
          descripcion: datos.descripcion,
          orden: datos.orden,
          activo: datos.activo,
        );
      }
      await _cargar();
      if (!mounted) return;
      context.read<TransporteProvider>().cargarInterprovincial();
      _msg(destino == null ? 'Destino agregado.' : 'Destino actualizado.');
    } on ExcepcionAuth catch (e) {
      _msg(e.mensaje);
    } catch (_) {
      _msg('No se pudo guardar el destino.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _alternarActivo(DestinoInterprovincial destino) async {
    final repo = context.read<RepositorioTransporte>();
    setState(() => _guardando = true);
    try {
      await repo.actualizarDestino(destino.id!, activo: !destino.activo);
      await _cargar();
      if (!mounted) return;
      context.read<TransporteProvider>().cargarInterprovincial();
      _msg(destino.activo ? 'Destino desactivado.' : 'Destino activado.');
    } on ExcepcionAuth catch (e) {
      _msg(e.mensaje);
    } catch (_) {
      _msg('No se pudo actualizar el destino.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _eliminar(DestinoInterprovincial destino) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar destino'),
        content: Text(
          '¿Seguro que deseas eliminar el destino ${destino.provincia}?',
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
    final repo = context.read<RepositorioTransporte>();
    setState(() => _guardando = true);
    try {
      await repo.eliminarDestino(destino.id!);
      await _cargar();
      if (!mounted) return;
      context.read<TransporteProvider>().cargarInterprovincial();
      _msg('Destino eliminado.');
    } on ExcepcionAuth catch (e) {
      _msg(e.mensaje);
    } catch (_) {
      _msg('No se pudo eliminar el destino.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Destinos interprovinciales'),
        actions: [
          IconButton(
            onPressed: _cargando ? null : _cargar,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: _guardando ? null : () => _guardar(null),
            icon: const Icon(Icons.add_location_alt_outlined),
          ),
        ],
      ),
      body: _cuerpo(),
    );
  }

  Widget _cuerpo() {
    if (_cargando && _destinos.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _destinos.isEmpty) {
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
    if (_destinos.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Aún no hay destinos. Usa el botón + para agregar el primero.',
            textAlign: TextAlign.center,
            style: TextStyle(color: TemaApp.textoSecundario),
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: _destinos.length,
        itemBuilder: (context, i) {
          final d = _destinos[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: TemaApp.azulClaro,
                child: Icon(
                  d.activo
                      ? Icons.location_city_outlined
                      : Icons.location_off_outlined,
                  color: TemaApp.azulInstitucional,
                ),
              ),
              title: Text(d.provincia),
              subtitle: Text(
                [
                  d.puntoSalida.isEmpty ? 'Salida por confirmar' : d.puntoSalida,
                  d.horarios.isEmpty ? 'Horario por confirmar' : d.horarios,
                  d.activo ? 'Activo' : 'Inactivo',
                ].join(' · '),
              ),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                enabled: !_guardando,
                onSelected: (v) {
                  if (v == 'editar') _guardar(d);
                  if (v == 'activo') _alternarActivo(d);
                  if (v == 'eliminar') _eliminar(d);
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'editar',
                    child: Text('Editar'),
                  ),
                  PopupMenuItem(
                    value: 'activo',
                    child: Text(d.activo ? 'Desactivar' : 'Activar'),
                  ),
                  const PopupMenuItem(
                    value: 'eliminar',
                    child: Text('Eliminar'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FormularioDestino extends StatefulWidget {
  const _FormularioDestino({this.destino});

  final DestinoInterprovincial? destino;

  @override
  State<_FormularioDestino> createState() => _FormularioDestinoState();
}

class _FormularioDestinoState extends State<_FormularioDestino> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _provincia;
  late final TextEditingController _puntoSalida;
  late final TextEditingController _horarios;
  late final TextEditingController _descripcion;
  late final TextEditingController _orden;
  late bool _activo;

  @override
  void initState() {
    super.initState();
    final d = widget.destino;
    _provincia = TextEditingController(text: d?.provincia ?? '');
    _puntoSalida = TextEditingController(text: d?.puntoSalida ?? '');
    _horarios = TextEditingController(text: d?.horarios ?? '');
    _descripcion = TextEditingController(text: d?.descripcion ?? '');
    _orden = TextEditingController(text: '${d?.orden ?? 0}');
    _activo = d?.activo ?? true;
  }

  @override
  void dispose() {
    _provincia.dispose();
    _puntoSalida.dispose();
    _horarios.dispose();
    _descripcion.dispose();
    _orden.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop<_DatosDestino>(context, (
      provincia: _provincia.text.trim(),
      puntoSalida: _puntoSalida.text.trim(),
      horarios: _horarios.text.trim(),
      descripcion: _descripcion.text.trim(),
      orden: int.tryParse(_orden.text.trim()) ?? 0,
      activo: _activo,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.destino == null ? 'Nuevo destino' : 'Editar destino',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: TemaApp.verdeOscuro,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _provincia,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Provincia',
                  prefixIcon: Icon(Icons.location_city_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Ingresa la provincia'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _puntoSalida,
                decoration: const InputDecoration(
                  labelText: 'Punto de salida',
                  hintText: 'Ej. Puerta principal del campus',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _horarios,
                decoration: const InputDecoration(
                  labelText: 'Horarios',
                  hintText: 'Ej. 07:00 y 17:00',
                  prefixIcon: Icon(Icons.schedule_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descripcion,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _orden,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Orden',
                  helperText: 'Los números menores se muestran primero.',
                  prefixIcon: Icon(Icons.sort_outlined),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Destino activo'),
                subtitle: const Text(
                  'Los destinos inactivos no se muestran a los estudiantes.',
                ),
                value: _activo,
                onChanged: (v) => setState(() => _activo = v),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _guardar,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Guardar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
