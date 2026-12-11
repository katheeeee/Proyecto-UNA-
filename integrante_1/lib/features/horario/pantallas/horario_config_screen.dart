import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/rutas.dart';
import '../../../core/tema.dart';
import '../providers/horario_provider.dart';

class HorarioConfigScreen extends StatelessWidget {
  const HorarioConfigScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tieneHorario = context.watch<HorarioProvider>().tieneHorario;
    return Scaffold(
      backgroundColor: TemaApp.fondoMenta,
      appBar: AppBar(
        backgroundColor: TemaApp.fondoMenta,
        elevation: 0,
        foregroundColor: TemaApp.verdeOscuro,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Configura tu horario',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: TemaApp.verdeOscuro,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tieneHorario
                    ? 'Puedes volver a cargar tu horario desde una foto o agregar clases manualmente.'
                    : 'Para mostrar tus clases del día, necesitamos tu horario. Elige cómo quieres registrarlo.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: TemaApp.textoSecundario, height: 1.4),
              ),
              const SizedBox(height: 28),
              _OpcionCard(
                icono: Icons.photo_camera_outlined,
                titulo: 'Subir foto de mi horario',
                descripcion: 'Toma una foto o elige una imagen de tu horario y lo leeremos automáticamente.',
                destacado: true,
                onTap: () => context.push(RutasApp.horarioFoto),
              ),
              const SizedBox(height: 16),
              _OpcionCard(
                icono: Icons.edit_calendar_outlined,
                titulo: 'Registrar manualmente',
                descripcion: 'Agrega tus clases una por una.',
                destacado: false,
                onTap: () => context.push(RutasApp.horarioNuevo),
              ),
              const Spacer(),
              if (tieneHorario)
                Center(
                  child: TextButton(
                    onPressed: () => context.pop(),
                    child: const Text('Volver a mi horario'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpcionCard extends StatelessWidget {
  const _OpcionCard({
    required this.icono,
    required this.titulo,
    required this.descripcion,
    required this.destacado,
    required this.onTap,
  });

  final IconData icono;
  final String titulo;
  final String descripcion;
  final bool destacado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fondo = destacado ? TemaApp.verdeOscuro : TemaApp.blanco;
    final colorTexto = destacado ? TemaApp.crema : TemaApp.verdeOscuro;
    final colorSub = destacado
        ? TemaApp.crema.withValues(alpha: 0.85)
        : TemaApp.textoSecundario;
    final colorIcono = destacado ? TemaApp.crema : TemaApp.verdePrincipal;
    return Material(
      color: fondo,
      borderRadius: BorderRadius.circular(20),
      elevation: destacado ? 0 : 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: destacado ? null : Border.all(color: TemaApp.bordeSuave),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: destacado
                      ? Colors.white.withValues(alpha: 0.14)
                      : TemaApp.menta.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icono, color: colorIcono, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: TextStyle(
                        color: colorTexto,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      descripcion,
                      style: TextStyle(
                        color: colorSub,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: colorTexto),
            ],
          ),
        ),
      ),
    );
  }
}
