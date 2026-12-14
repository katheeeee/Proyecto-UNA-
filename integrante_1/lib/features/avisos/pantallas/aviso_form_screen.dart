import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/formato_fechas.dart';
import '../../../core/tema.dart';
import '../../servicios/providers/servicios_provider.dart';
import '../modelos/aviso.dart';
import '../modelos/imagen_aviso.dart';
import '../providers/avisos_provider.dart';

class AvisoFormScreen extends StatefulWidget {
  const AvisoFormScreen({super.key, this.aviso, this.servicioInicial});
  final Aviso? aviso;
  final String? servicioInicial;
  @override
  State<AvisoFormScreen> createState() => _AvisoFormScreenState();
}

class _AvisoFormScreenState extends State<AvisoFormScreen> {
  static const int _tamanoMaximo = 5 * 1024 * 1024;
  static const Set<String> _extensiones = {'jpg', 'jpeg', 'png', 'webp'};
  static const Set<String> _mimes = {
    'image/jpeg',
    'image/jpg',
    'image/png',
    'image/webp',
  };

  final _form = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _titulo;
  late final TextEditingController _mensaje;
  String? _servicio;
  DateTime? _fechaEvento;
  ImagenAviso? _imagen;
  Uint8List? _preview;
  bool _quitarImagen = false;
  String? _errorImagen;

  bool get _edit => widget.aviso != null;

  @override
  void initState() {
    super.initState();
    final a = widget.aviso;
    _titulo = TextEditingController(text: a?.titulo ?? '');
    _mensaje = TextEditingController(text: a?.mensaje ?? '');
    _servicio = a?.servicioNombre ?? widget.servicioInicial;
    _fechaEvento = a?.fechaEvento;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final servicios = context.read<ServiciosProvider>();
      if (servicios.items.isEmpty) servicios.cargar();
    });
  }

  @override
  void dispose() {
    _titulo.dispose();
    _mensaje.dispose();
    super.dispose();
  }

  Future<void> _elegirImagen(ImageSource source) async {
    try {
      final archivo = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2200,
      );
      if (archivo == null) return;
      final bytes = await archivo.readAsBytes();
      if (!mounted) return;
      if (bytes.length > _tamanoMaximo) {
        setState(() {
          _errorImagen = 'La imagen no puede superar los 5 MB.';
        });
        return;
      }
      final partes = archivo.name.split('.');
      final extension = partes.length > 1 ? partes.last.toLowerCase() : 'jpg';
      final mime = _mime(archivo.mimeType, extension);
      if (mime == null || !_extensiones.contains(extension)) {
        setState(() {
          _errorImagen = 'Usa una imagen JPG, PNG o WEBP.';
        });
        return;
      }
      setState(() {
        _imagen = ImagenAviso(
          bytes: bytes,
          nombre: archivo.name,
          mime: mime,
        );
        _preview = bytes;
        _quitarImagen = false;
        _errorImagen = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorImagen = 'No se pudo abrir la imagen. Inténtalo de nuevo.';
      });
    }
  }

  String? _mime(String? mime, String extension) {
    if (mime != null && _mimes.contains(mime.toLowerCase())) {
      return mime.toLowerCase() == 'image/jpg' ? 'image/jpeg' : mime;
    }
    if (!_extensiones.contains(extension)) return null;
    if (extension == 'png') return 'image/png';
    if (extension == 'webp') return 'image/webp';
    return 'image/jpeg';
  }

  void _quitar() {
    setState(() {
      _imagen = null;
      _preview = null;
      _quitarImagen = true;
      _errorImagen = null;
    });
  }

  Future<void> _elegirFecha() async {
    final inicial = _fechaEvento ?? DateTime.now().add(const Duration(days: 1));
    final fecha = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      helpText: 'Fecha del evento',
    );
    if (fecha == null || !mounted) return;
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(inicial),
      helpText: 'Hora del evento',
    );
    if (hora == null) return;
    setState(() {
      _fechaEvento = DateTime(
        fecha.year,
        fecha.month,
        fecha.day,
        hora.hour,
        hora.minute,
      );
    });
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    final p = context.read<AvisosProvider>();
    final ok = await p.guardar(
      id: widget.aviso?.id,
      titulo: _titulo.text,
      mensaje: _mensaje.text,
      servicio: _servicio!,
      fechaEvento: _fechaEvento,
      actualizarFechaEvento: _edit,
      imagen: _imagen,
      quitarImagen: _quitarImagen && _imagen == null,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(p.error ?? 'Error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final guardando = context.watch<AvisosProvider>().guardando;
    final cargandoServicios = context.watch<ServiciosProvider>().cargando;
    final nombres = context
        .watch<ServiciosProvider>()
        .items
        .where((s) => s.activo)
        .map((s) => s.nombre)
        .toSet()
        .toList()
      ..sort();
    if (_servicio != null &&
        _servicio!.trim().isNotEmpty &&
        !nombres.contains(_servicio)) {
      nombres.add(_servicio!);
    }
    final seleccion = nombres.contains(_servicio) ? _servicio : null;

    return Scaffold(
      appBar: AppBar(title: Text(_edit ? 'Editar aviso' : 'Nuevo aviso')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _titulo,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Título',
                    prefixIcon: Icon(Icons.title_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Ingresa el título' : null,
                ),
                const SizedBox(height: 14),
                if (cargandoServicios && nombres.isEmpty)
                  const LinearProgressIndicator()
                else
                  DropdownButtonFormField<String>(
                    key: ValueKey(nombres.join('|')),
                    initialValue: seleccion,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Servicio',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: nombres
                        .map(
                          (nombre) => DropdownMenuItem(
                            value: nombre,
                            child: Text(nombre, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _servicio = v),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Elige el servicio' : null,
                  ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _mensaje,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Mensaje',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ingresa el mensaje'
                      : null,
                ),
                const SizedBox(height: 18),
                _BloqueImagen(
                  preview: _preview,
                  urlExistente: _quitarImagen ? null : widget.aviso?.imagenUrl,
                  error: _errorImagen,
                  onGaleria: guardando
                      ? null
                      : () => _elegirImagen(ImageSource.gallery),
                  onCamara: guardando
                      ? null
                      : () => _elegirImagen(ImageSource.camera),
                  onQuitar: (_preview != null ||
                          (!_quitarImagen && widget.aviso?.imagenUrl != null))
                      ? _quitar
                      : null,
                ),
                const SizedBox(height: 18),
                Text(
                  'Fecha del evento (opcional)',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: guardando ? null : _elegirFecha,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.event_outlined),
                      hintText: 'Sin fecha de evento',
                      suffixIcon: _fechaEvento == null
                          ? null
                          : IconButton(
                              tooltip: 'Quitar fecha',
                              onPressed: () =>
                                  setState(() => _fechaEvento = null),
                              icon: const Icon(Icons.close),
                            ),
                    ),
                    child: Text(
                      _fechaEvento == null
                          ? 'Toca para elegir fecha y hora'
                          : '${FormatoFechas.fechaLarga(_fechaEvento!)} · ${FormatoFechas.hora(_fechaEvento!)}',
                      style: TextStyle(
                        color: _fechaEvento == null
                            ? TemaApp.textoSecundario
                            : TemaApp.textoPrincipal,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: guardando ? null : _guardar,
                  child: guardando
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_edit ? 'Guardar' : 'Publicar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BloqueImagen extends StatelessWidget {
  const _BloqueImagen({
    required this.preview,
    required this.urlExistente,
    required this.error,
    required this.onGaleria,
    required this.onCamara,
    required this.onQuitar,
  });

  final Uint8List? preview;
  final String? urlExistente;
  final String? error;
  final VoidCallback? onGaleria;
  final VoidCallback? onCamara;
  final VoidCallback? onQuitar;

  @override
  Widget build(BuildContext context) {
    final hayImagen = preview != null || urlExistente != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Imagen del evento (opcional)',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (hayImagen)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: preview != null
                ? Image.memory(
                    preview!,
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  )
                : Image.network(
                    urlExistente!,
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      height: 190,
                      color: TemaApp.menta,
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image_outlined),
                    ),
                  ),
          )
        else
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: TemaApp.menta.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: TemaApp.bordeSuave),
            ),
            alignment: Alignment.center,
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.image_outlined, color: TemaApp.verdeOscuro),
                SizedBox(height: 6),
                Text(
                  'Sin imagen',
                  style: TextStyle(color: TemaApp.textoSecundario),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onGaleria,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galería'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onCamara,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Cámara'),
              ),
            ),
            if (onQuitar != null) ...[
              const SizedBox(width: 6),
              IconButton(
                onPressed: onQuitar,
                tooltip: 'Quitar imagen',
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 4),
        const Text(
          'JPG, PNG o WEBP · máximo 5 MB.',
          style: TextStyle(fontSize: 12, color: TemaApp.textoSecundario),
        ),
      ],
    );
  }
}
