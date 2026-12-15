import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/constantes.dart';

import '../../../core/almacen_sesion.dart';
import '../modelos/usuario.dart';
import '../repositorios/excepcion_auth.dart';
import '../repositorios/repositorio_auth.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repositorio, this._almacen);

  final RepositorioAuth _repositorio;
  final AlmacenSesion _almacen;

  bool _autenticado = false;
  bool _cargando = true;
  bool _procesando = false;
  bool _mostrarBienvenida = false;
  String? _token;
  Usuario? _usuario;
  String? _error;

  bool get autenticado => _autenticado;
  bool get cargando => _cargando;
  bool get procesando => _procesando;
  bool get mostrarBienvenida => _mostrarBienvenida;
  String? get token => _token;
  Usuario? get usuario => _usuario;
  String? get error => _error;

  Future<void> init() async {
    _cargando = true;
    notifyListeners();

    final token = await _almacen.leerToken();
    if (token == null || token.isEmpty) {
      _cargando = false;
      _autenticado = false;
      notifyListeners();
      return;
    }

    try {
      final usuario = await _repositorio.restaurarSesion(token);
      _token = token;
      _usuario = usuario;
      _autenticado = true;
    } on ExcepcionAuth {
      await _almacen.eliminarToken();
      _token = null;
      _usuario = null;
      _autenticado = false;
    } catch (_) {
      _token = null;
      _usuario = null;
      _autenticado = false;
    }

    _cargando = false;
    notifyListeners();
  }

  Future<bool> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async {
    _procesando = true;
    _error = null;
    notifyListeners();

    try {
      final sesion = await _repositorio.iniciarSesion(
        correo: correo.trim(),
        contrasena: contrasena,
      );
      await _almacen.guardarToken(sesion.token);
      _token = sesion.token;
      _usuario = sesion.usuario;
      _autenticado = true;
      _mostrarBienvenida = true;
      return true;
    } on ExcepcionAuth catch (excepcion) {
      _error = excepcion.mensaje;
      return false;
    } catch (_) {
      _error = 'No se pudo conectar con el servidor. Inténtalo de nuevo.';
      return false;
    } finally {
      _procesando = false;
      notifyListeners();
    }
  }

  Future<bool> registrar({
    required String nombreCompleto,
    required String correo,
    required String escuelaProfesional,
    required String contrasena,
    String telefono = '',
  }) async {
    _procesando = true;
    _error = null;
    notifyListeners();

    try {
      await _repositorio.registrar(
        nombreCompleto: nombreCompleto.trim(),
        correo: correo.trim(),
        escuelaProfesional: escuelaProfesional.trim(),
        contrasena: contrasena,
        telefono: telefono.trim(),
      );
      final sesion = await _repositorio.iniciarSesion(
        correo: correo.trim(),
        contrasena: contrasena,
      );
      await _almacen.guardarToken(sesion.token);
      _token = sesion.token;
      _usuario = sesion.usuario;
      _autenticado = true;
      _mostrarBienvenida = true;
      return true;
    } on ExcepcionAuth catch (excepcion) {
      _error = excepcion.mensaje;
      return false;
    } catch (_) {
      _error = 'No se pudo completar el registro. Inténtalo de nuevo.';
      return false;
    } finally {
      _procesando = false;
      notifyListeners();
    }
  }

  Future<bool> iniciarSesionConGoogle() async {
    _procesando = true;
    _error = null;
    notifyListeners();
    GoogleSignIn? google;
    try {
      google = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: Constantes.googleServerClientId.isEmpty
            ? null
            : Constantes.googleServerClientId,
      );
      final cuenta = await google.signIn().timeout(
        const Duration(seconds: 60),
        onTimeout: () => throw TimeoutException('signIn'),
      );
      if (cuenta == null) {
        return false;
      }
      final correo = cuenta.email.trim().toLowerCase();
      if (!correo.endsWith('@est.unap.edu.pe')) {
        await google.signOut();
        _error = 'Usa tu correo institucional (@est.unap.edu.pe).';
        return false;
      }
      final authGoogle = await cuenta.authentication.timeout(
        const Duration(seconds: 20),
        onTimeout: () => throw TimeoutException('authentication'),
      );
      final idToken = authGoogle.idToken;
      if (idToken == null || idToken.isEmpty) {
        await google.signOut();
        _error = 'No se pudo obtener el token de Google. Revisa la configuración (SHA/Web Client ID) y vuelve a generar el google-services.json.';
        return false;
      }
      final sesion = await _repositorio
          .iniciarSesionConGoogle(idToken: idToken)
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () => throw TimeoutException('backend'),
          );
      await _almacen.guardarToken(sesion.token);
      _token = sesion.token;
      _usuario = sesion.usuario;
      _autenticado = true;
      _mostrarBienvenida = true;
      return true;
    } on PlatformException catch (e) {
      try {
        await google?.signOut();
      } catch (_) {}
      final codigo = e.code.toLowerCase();
      debugPrint('GoogleSignIn PlatformException code=${e.code} message=${e.message} details=${e.details}');
      if (codigo == 'sign_in_canceled') {
        return false;
      }
      if (codigo == 'network_error') {
        _error = 'Sin conexión. Revisa tu internet e inténtalo de nuevo.';
      } else if (codigo == 'sign_in_failed') {
        _error = 'No se pudo iniciar sesión con Google (${e.message ?? e.code}). Revisa SHA y google-services.json en Firebase.';
      } else {
        _error = 'No se pudo iniciar sesión con Google (${e.code}). Revisa la configuración de Google/Firebase.';
      }
      return false;
    } on TimeoutException catch (e) {
      try {
        await google?.signOut();
      } catch (_) {}
      final paso = e.message ?? '';
      if (paso == 'backend') {
        _error = 'El servidor tardó demasiado en responder. Revisa la conexión con el backend.';
      } else {
        _error = 'Google no respondió a tiempo. Revisa la configuración de Firebase/Google (SHA y google-services.json) e inténtalo de nuevo.';
      }
      return false;
    } on ExcepcionAuth catch (excepcion) {
      try {
        await google?.signOut();
      } catch (_) {}
      _error = excepcion.mensaje;
      return false;
    } catch (e) {
      try {
        await google?.signOut();
      } catch (_) {}
      debugPrint('GoogleSignIn error: $e');
      _error = 'No se pudo iniciar sesión con Google. (${e.runtimeType})';
      return false;
    } finally {
      _procesando = false;
      notifyListeners();
    }
  }

  Future<bool> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async {
    _procesando = true;
    _error = null;
    notifyListeners();

    try {
      final token = await _repositorio.cambiarContrasena(
        actual: actual,
        nueva: nueva,
      );
      await _almacen.guardarToken(token);
      _token = token;
      return true;
    } on ExcepcionAuth catch (excepcion) {
      _error = excepcion.mensaje;
      return false;
    } catch (_) {
      _error = 'No se pudo conectar con el servidor. Inténtalo de nuevo.';
      return false;
    } finally {
      _procesando = false;
      notifyListeners();
    }
  }

  Future<void> cerrarSesion() async {
    try {
      await _repositorio.cerrarSesion();
    } catch (_) {}
    await _almacen.eliminarToken();
    _token = null;
    _usuario = null;
    _autenticado = false;
    _mostrarBienvenida = false;
    _error = null;
    notifyListeners();
  }

  void consumirBienvenida() {
    if (!_mostrarBienvenida) return;
    _mostrarBienvenida = false;
    notifyListeners();
  }

  void actualizarUsuario(Usuario usuario) {
    _usuario = usuario;
    notifyListeners();
  }

  void limpiarError() {
    if (_error == null) {
      return;
    }
    _error = null;
    notifyListeners();
  }
}
