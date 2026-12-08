import 'usuario.dart';

class Sesion {
  const Sesion({required this.token, required this.usuario});

  final String token;
  final Usuario usuario;

  factory Sesion.fromJson(Map<String, dynamic> json) {
    final datosUsuario = json['usuario'];
    return Sesion(
      token: '${json['token'] ?? ''}',
      usuario: datosUsuario is Map
          ? Usuario.fromJson(Map<String, dynamic>.from(datosUsuario))
          : Usuario.fromJson(json),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'usuario': usuario.toJson(),
    };
  }
}
