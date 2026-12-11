import 'package:flutter/foundation.dart';

import '../modelos/servicio_social.dart';
import '../repositorios/repositorio_servicio_social.dart';

class ServicioSocialProvider extends ChangeNotifier {
  ServicioSocialProvider(this._repo);
  final RepositorioServicioSocial _repo;

  RespuestaServicioSocial? _datos;
  bool _cargando = false;
  String? _error;

  RespuestaServicioSocial? get datos => _datos;
  bool get cargando => _cargando;
  String? get error => _error;
  ServicioSocialInfo? get servicio => _datos?.servicio;
  List<HorarioAtencionSocialModel> get horarios => _datos?.horarios ?? const [];

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      _datos = await _repo.obtener();
    } catch (e) {
      _error = e.toString();
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  bool get estaAbiertoAhora => estaAbiertoEn(DateTime.now());

  bool estaAbiertoEn(DateTime momento) {
    final dia = momento.weekday;
    for (final h in horarios) {
      if (h.diaSemana != dia) continue;
      final ini = _minutos(h.horaInicio);
      final fin = _minutos(h.horaFin);
      if (ini == null || fin == null) continue;
      final actual = momento.hour * 60 + momento.minute;
      if (actual >= ini && actual < fin) return true;
    }
    return false;
  }

  String get horarioGeneralTexto {
    if (horarios.isEmpty) return 'Horario no disponible';
    final dias = horarios.map((h) => h.diaSemana).toSet().toList()..sort();
    final h = horarios.first;
    return '${_rangoDias(dias)}, ${_fmtHora(h.horaInicio)} a ${_fmtHora(h.horaFin)}';
  }

  static String _rangoDias(List<int> dias) {
    const nombres = {
      1: 'Lunes',
      2: 'Martes',
      3: 'Miércoles',
      4: 'Jueves',
      5: 'Viernes',
      6: 'Sábado',
      7: 'Domingo',
    };
    if (dias.isEmpty) return '';
    if (dias.length == 1) return nombres[dias.first] ?? '';
    bool consecutivos = true;
    for (var i = 1; i < dias.length; i++) {
      if (dias[i] != dias[i - 1] + 1) {
        consecutivos = false;
        break;
      }
    }
    final primero = nombres[dias.first] ?? '';
    final ultimo = nombres[dias.last] ?? '';
    if (consecutivos) return '$primero a $ultimo';
    return dias
        .map((d) => nombres[d] ?? '')
        .where((e) => e.isNotEmpty)
        .join(', ');
  }

  static int? _minutos(String hhmmss) {
    final p = hhmmss.split(':');
    if (p.length < 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  static String _fmtHora(String hhmmss) {
    final p = hhmmss.split(':');
    if (p.length < 2) return hhmmss;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null) return hhmmss;
    final sufijo = h < 12 ? 'a. m.' : 'p. m.';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    final mm = m.toString().padLeft(2, '0');
    return '$h12:$mm $sufijo';
  }
}
