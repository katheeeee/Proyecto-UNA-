class Validadores {
  static final RegExp _correo = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
  static final RegExp _telefono = RegExp(r'^\d{9}$');
  static const String dominioInstitucional = '@est.unap.edu.pe';

  static String? obligatorio(String? valor, {required String campo}) {
    if (valor == null || valor.trim().isEmpty) {
      return 'Ingresa $campo';
    }
    return null;
  }

  static String? correo(String? valor) {
    final requerido = obligatorio(valor, campo: 'tu correo');
    if (requerido != null) {
      return requerido;
    }
    if (!_correo.hasMatch(valor!.trim())) {
      return 'Ingresa un correo válido';
    }
    return null;
  }

  static String? correoInstitucional(String? valor) {
    final error = correo(valor);
    if (error != null) {
      return error;
    }
    if (!valor!.trim().toLowerCase().endsWith(dominioInstitucional)) {
      return 'Use su correo institucional (@est.unap.edu.pe).';
    }
    return null;
  }

  static String? contrasena(String? valor) {
    final requerido = obligatorio(valor, campo: 'tu contraseña');
    if (requerido != null) {
      return requerido;
    }
    if (valor!.length < 8) {
      return 'La contraseña debe tener al menos 8 caracteres';
    }
    return null;
  }

  static String? confirmarContrasena(String? valor, String contrasena) {
    final requerido = obligatorio(
      valor,
      campo: 'la confirmación de contraseña',
    );
    if (requerido != null) {
      return requerido;
    }
    if (valor != contrasena) {
      return 'Las contraseñas no coinciden';
    }
    return null;
  }

  static String? telefono(String? valor) {
    final requerido = obligatorio(valor, campo: 'tu teléfono');
    if (requerido != null) {
      return requerido;
    }
    final limpio = valor!.trim().replaceAll(' ', '');
    if (!_telefono.hasMatch(limpio)) {
      return 'Ingresa un teléfono válido de 9 dígitos';
    }
    return null;
  }
}
