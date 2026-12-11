import 'package:flutter/material.dart';

import '../tema.dart';

class CampanaAvisos extends StatelessWidget {
  const CampanaAvisos({
    super.key,
    required this.haySinLeer,
    required this.onTap,
  });

  final bool haySinLeer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TemaApp.blanco,
      shape: const CircleBorder(),
      elevation: 1.5,
      shadowColor: Colors.black12,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                color: TemaApp.verdeOscuro,
              ),
              if (haySinLeer)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE85D5D),
                      shape: BoxShape.circle,
                      border: Border.all(color: TemaApp.blanco, width: 1.2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
