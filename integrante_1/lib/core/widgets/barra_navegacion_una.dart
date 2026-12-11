import 'package:flutter/material.dart';

import '../tema.dart';

class BarraNavegacionUna extends StatelessWidget {
  const BarraNavegacionUna({
    super.key,
    required this.indiceActual,
    required this.onSeleccion,
    required this.onCentro,
  });

  final int indiceActual;
  final ValueChanged<int> onSeleccion;
  final VoidCallback onCentro;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return SizedBox(
      height: 76 + bottom,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: 68 + bottom,
            decoration: const BoxDecoration(
              color: TemaApp.blanco,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 16,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            padding: EdgeInsets.only(left: 8, right: 8, bottom: bottom),
            child: Row(
              children: [
                _Item(
                  icono: Icons.home_outlined,
                  iconoActivo: Icons.home_rounded,
                  etiqueta: 'Inicio',
                  activo: indiceActual == 0,
                  onTap: () => onSeleccion(0),
                ),
                _Item(
                  icono: Icons.calendar_month_outlined,
                  iconoActivo: Icons.calendar_month_rounded,
                  etiqueta: 'Horario',
                  activo: indiceActual == 1,
                  onTap: () => onSeleccion(1),
                ),
                const Expanded(child: SizedBox()),
                _Item(
                  icono: Icons.assignment_outlined,
                  iconoActivo: Icons.assignment_rounded,
                  etiqueta: 'Actividades',
                  activo: indiceActual == 2,
                  onTap: () => onSeleccion(2),
                ),
                _Item(
                  icono: Icons.person_outline_rounded,
                  iconoActivo: Icons.person_rounded,
                  etiqueta: 'Perfil',
                  activo: indiceActual == 3,
                  onTap: () => onSeleccion(3),
                ),
              ],
            ),
          ),
          Positioned(
            top: -18,
            child: GestureDetector(
              onTap: onCentro,
              child: Transform.rotate(
                angle: 0.78539816339,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: TemaApp.verdePrincipal,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33438883),
                        blurRadius: 12,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Transform.rotate(
                    angle: -0.78539816339,
                    child: const Icon(
                      Icons.grid_view_rounded,
                      color: TemaApp.cremaLogo,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icono,
    required this.iconoActivo,
    required this.etiqueta,
    required this.activo,
    required this.onTap,
  });

  final IconData icono;
  final IconData iconoActivo;
  final String etiqueta;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = activo ? TemaApp.verdeOscuro : const Color(0xFF9AA7A6);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(activo ? iconoActivo : icono, color: color, size: 24),
              const SizedBox(height: 4),
              Text(
                etiqueta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
