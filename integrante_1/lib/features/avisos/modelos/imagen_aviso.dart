import 'dart:typed_data';

class ImagenAviso {
  const ImagenAviso({
    required this.bytes,
    required this.nombre,
    required this.mime,
  });

  final Uint8List bytes;
  final String nombre;
  final String mime;

  int get tamano => bytes.length;
}
