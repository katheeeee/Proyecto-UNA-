import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/almacen_sesion.dart';
import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../../../core/widgets/logo_una_plus.dart';

class CargaScreen extends StatefulWidget {
  const CargaScreen({super.key});

  @override
  State<CargaScreen> createState() => _CargaScreenState();
}

class _CargaScreenState extends State<CargaScreen> {
  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    final almacen = context.read<AlmacenSesion>();
    final resultados = await Future.wait<Object?>([
      almacen.leerToken(),
      Future<void>.delayed(const Duration(milliseconds: 2400)),
    ]);
    if (!mounted) return;
    final token = resultados[0] as String?;
    if (token != null && token.isNotEmpty) {
      context.go(RutasApp.inicio);
    } else {
      context.go(RutasApp.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TemaApp.verdePrincipal,
      body: Stack(
        children: [
          const Positioned.fill(child: _PatronAcademico()),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LogoUnaPlus(
                    color: TemaApp.cremaLogo,
                    tamanoIcono: 72,
                    tamanoTexto: 42,
                  ),
                  const SizedBox(height: 36),
                  const SizedBox(
                    width: 34,
                    height: 34,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        TemaApp.cremaLogo,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PatronAcademico extends StatelessWidget {
  const _PatronAcademico();

  @override
  Widget build(BuildContext context) {
    final iconos = <IconData>[
      Icons.school_outlined,
      Icons.menu_book_outlined,
      Icons.directions_bus_outlined,
      Icons.medical_services_outlined,
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final ancho = constraints.maxWidth;
        final alto = constraints.maxHeight;
        final items = <Widget>[];
        final random = math.Random(7);
        for (var fila = 0; fila < 7; fila++) {
          for (var col = 0; col < 4; col++) {
            final icono = iconos[(fila + col) % iconos.length];
            final dx =
                (col * ancho / 4) +
                (fila.isEven ? 10 : ancho / 8) +
                random.nextDouble() * 18;
            final dy = (fila * alto / 7) + random.nextDouble() * 24;
            items.add(
              Positioned(
                left: dx,
                top: dy,
                child: Transform.rotate(
                  angle: ((fila + col) % 2 == 0 ? -1 : 1) * 0.18,
                  child: Icon(
                    icono,
                    size: 34,
                    color: TemaApp.cremaLogo.withValues(alpha: 0.10),
                  ),
                ),
              ),
            );
          }
        }
        return Stack(children: items);
      },
    );
  }
}
