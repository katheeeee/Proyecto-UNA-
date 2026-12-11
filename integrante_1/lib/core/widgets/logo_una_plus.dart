import 'package:flutter/material.dart';

import '../tema.dart';

class LogoUnaPlus extends StatelessWidget {
  const LogoUnaPlus({
    super.key,
    this.color = TemaApp.verdeOscuro,
    this.tamanoIcono = 54,
    this.tamanoTexto = 34,
    this.mostrarTexto = true,
  });

  final Color color;
  final double tamanoIcono;
  final double tamanoTexto;
  final bool mostrarTexto;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.school_rounded, color: color, size: tamanoIcono),
        if (mostrarTexto) ...[
          const SizedBox(height: 8),
          Text(
            'UNA+',
            style: TextStyle(
              color: color,
              fontSize: tamanoTexto,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              height: 1,
            ),
          ),
        ],
      ],
    );
  }
}
