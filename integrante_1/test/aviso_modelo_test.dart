import 'package:flutter_test/flutter_test.dart';
import 'package:integrante_1/features/avisos/modelos/aviso.dart';

void main() {
  test('interpreta imagen, fecha de evento y datos base', () {
    final aviso = Aviso.fromJson({
      'id': 7,
      'titulo': 'Feria',
      'mensaje': 'Feria de ciencias.',
      'servicio_id': 6,
      'servicio': 'Eventos universitarios',
      'fecha_actualizacion': '2026-12-01T10:00:00Z',
      'fecha_evento': '2026-12-20T15:00:00Z',
      'imagen_url': 'http://192.168.1.5:8000/media/avisos/foto.jpg',
    });

    expect(aviso.id, 7);
    expect(aviso.servicioNombre, 'Eventos universitarios');
    expect(aviso.imagenUrl, endsWith('/media/avisos/foto.jpg'));
    expect(aviso.fechaEvento, isNotNull);
    expect(aviso.fechaEvento!.isUtc, isFalse);
  });

  test('acepta avisos sin imagen ni fecha de evento', () {
    final aviso = Aviso.fromJson({
      'id': 1,
      'titulo': 'Comunicado',
      'mensaje': 'Mensaje',
      'servicio_id': 1,
      'servicio': 'Comedor universitario',
      'fecha_actualizacion': '2026-12-01T10:00:00Z',
      'imagen_url': null,
      'fecha_evento': null,
    });

    expect(aviso.imagenUrl, isNull);
    expect(aviso.fechaEvento, isNull);
    expect(aviso.tieneEvento, isFalse);
  });
}
