import 'package:flutter/material.dart';

import '../tema.dart';

class AvatarIniciales extends StatelessWidget {
  const AvatarIniciales({super.key, required this.nombre, this.radio = 22});

  final String nombre;
  final double radio;

  String get _iniciales {
    final partes = nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (partes.isEmpty) return 'U';
    if (partes.length == 1) return partes.first.characters.first.toUpperCase();
    return (partes.first.characters.first + partes[1].characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radio,
      backgroundColor: TemaApp.menta,
      child: Text(
        _iniciales,
        style: TextStyle(
          color: TemaApp.verdeOscuro,
          fontWeight: FontWeight.w700,
          fontSize: radio * 0.75,
        ),
      ),
    );
  }
}
