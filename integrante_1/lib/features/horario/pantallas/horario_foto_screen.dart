import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../providers/horario_provider.dart';

class HorarioFotoScreen extends StatefulWidget {
  const HorarioFotoScreen({super.key});

  @override
  State<HorarioFotoScreen> createState() => _HorarioFotoScreenState();
}

class _HorarioFotoScreenState extends State<HorarioFotoScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _bytes;
  String? _nombre;
  String? _mime;

  Future<void> _elegir(ImageSource source) async {
    try {
      final archivo = await _picker.pickImage(
        source: source,
        imageQuality: 100,
        maxWidth: 2200,
      );
      if (archivo == null) return;
      final bytes = await archivo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _nombre = archivo.name;
        _mime = archivo.mimeType;
      });
      context.read<HorarioProvider>().limpiarErrorAnalisis();
    } catch (_) {
      _mensaje('No se pudo abrir la imagen. Inténtalo de nuevo.');
    }
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _analizar() async {
    final bytes = _bytes;
    if (bytes == null) {
      _mensaje('Primero elige una foto de tu horario.');
      return;
    }
    final provider = context.read<HorarioProvider>();
    final ok = await provider.analizarFoto(
      bytes: bytes,
      nombreArchivo: _nombre ?? 'horario.jpg',
      tipoContenido: _mime,
    );
    if (!mounted) return;
    if (ok) {
      context.push(RutasApp.horarioRevision);
    } else {
      _mensaje(provider.errorAnalisis ?? 'No se pudo analizar la foto.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final analizando = context.watch<HorarioProvider>().analizando;
    final error = context.watch<HorarioProvider>().errorAnalisis;
    return Scaffold(
      backgroundColor: TemaApp.fondoMenta,
      appBar: AppBar(
        backgroundColor: TemaApp.fondoMenta,
        elevation: 0,
        foregroundColor: TemaApp.verdeOscuro,
        title: const Text('Subir foto'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Foto de tu horario',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: TemaApp.verdeOscuro,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Usa una imagen clara donde se vean los días y las horas de tus clases.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: TemaApp.textoSecundario, height: 1.4),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: TemaApp.blanco,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: TemaApp.bordeSuave),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _bytes == null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.image_outlined,
                                  size: 64,
                                  color: TemaApp.verdePrincipal.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Aún no has seleccionado una imagen',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: TemaApp.textoSecundario,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : InteractiveViewer(
                          minScale: 1,
                          maxScale: 4,
                          child: Image.memory(_bytes!, fit: BoxFit.contain),
                        ),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF2CACA)),
                  ),
                  child: Text(
                    error,
                    style: const TextStyle(
                      color: Color(0xFF8B2E2E),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: analizando
                          ? null
                          : () => _elegir(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Galería'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: analizando
                          ? null
                          : () => _elegir(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Cámara'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: analizando ? null : _analizar,
                child: analizando
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: TemaApp.crema,
                            ),
                          ),
                          SizedBox(width: 12),
                          Text('Leyendo tu horario…'),
                        ],
                      )
                    : const Text('Analizar horario'),
              ),
              if (analizando) ...[
                const SizedBox(height: 10),
                const Text(
                  'Esto puede tardar unos segundos. No cierres esta pantalla.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: TemaApp.textoSecundario,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              TextButton(
                onPressed: analizando
                    ? null
                    : () => context.push(RutasApp.horarioNuevo),
                child: const Text('Registrar manualmente'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
