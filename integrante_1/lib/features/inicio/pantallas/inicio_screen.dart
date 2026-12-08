import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formato_fechas.dart';
import '../../../core/tema.dart';
import '../../auth/modelos/actividad.dart';
import '../../auth/providers/auth_provider.dart';
import '../../horario/modelos/bloque_horario.dart';
import '../modelos/resumen_inicio.dart';
import '../providers/inicio_provider.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<InicioProvider>().cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final inicio = context.watch<InicioProvider>();
    final nombre = auth.usuario?.nombreCompleto ?? 'estudiante';
    final primerNombre = nombre.trim().split(' ').first;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: TemaApp.azulInstitucional,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.school_outlined, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            const Text('UNA+'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: inicio.cargando ? null : () => context.read<InicioProvider>().cargar(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<InicioProvider>().cargar(),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Hola, $primerNombre',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Resumen del día',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: TemaApp.textoSecundario),
            ),
            const SizedBox(height: 16),
            if (inicio.cargando && inicio.resumen == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (inicio.error != null && inicio.resumen == null)
              _ErrorEstado(mensaje: inicio.error!, onReintentar: () => context.read<InicioProvider>().cargar())
            else if (inicio.resumen != null)
              _Contenido(resumen: inicio.resumen!),
          ],
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.resumen});

  final ResumenInicio resumen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _Contador(icono: Icons.today_outlined, etiqueta: 'Clases hoy', cantidad: resumen.clasesHoy.length)),
            const SizedBox(width: 10),
            Expanded(child: _Contador(icono: Icons.assignment_outlined, etiqueta: 'Pendientes', cantidad: resumen.actividadesPendientes.length)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _Contador(icono: Icons.warning_amber_outlined, etiqueta: 'Vencidas', cantidad: resumen.actividadesVencidas)),
            const SizedBox(width: 10),
            Expanded(child: _Contador(icono: Icons.notifications_none_outlined, etiqueta: 'Sin leer', cantidad: resumen.recordatoriosSinLeer)),
          ],
        ),
        const SizedBox(height: 20),
        _Seccion(
          titulo: 'Clases de hoy',
          vacio: 'No tienes clases programadas para hoy.',
          hijos: resumen.clasesHoy.map((b) => _ItemClase(bloque: b)).toList(),
        ),
        const SizedBox(height: 16),
        _Seccion(
          titulo: 'Actividades pendientes',
          vacio: 'No tienes actividades pendientes.',
          hijos: resumen.actividadesPendientes.map((a) => _ItemActividad(actividad: a)).toList(),
        ),
        if (resumen.avisosRecientes.isNotEmpty) ...[
          const SizedBox(height: 16),
          _Seccion(
            titulo: 'Avisos recientes',
            vacio: '',
            hijos: resumen.avisosRecientes
                .map((a) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.campaign_outlined, color: TemaApp.azulInstitucional),
                      title: Text(a.titulo),
                      subtitle: Text(a.servicio),
                    ))
                .toList(),
          ),
        ],
      ],
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.vacio, required this.hijos});

  final String titulo;
  final String vacio;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (hijos.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(vacio, style: const TextStyle(color: TemaApp.textoSecundario)),
              )
            else
              ..._separar(hijos),
          ],
        ),
      ),
    );
  }

  List<Widget> _separar(List<Widget> items) {
    final out = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      out.add(items[i]);
      if (i < items.length - 1) out.add(const Divider(height: 1));
    }
    return out;
  }
}

class _ItemClase extends StatelessWidget {
  const _ItemClase({required this.bloque});
  final BloqueHorario bloque;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.schedule_outlined, color: TemaApp.azulInstitucional),
      title: Text(bloque.curso),
      subtitle: Text(bloque.aula.isEmpty ? bloque.dia : '${bloque.aula} · ${bloque.docente}'.trim()),
      trailing: Text('${bloque.horaInicio}\n${bloque.horaFin}', textAlign: TextAlign.right,
          style: const TextStyle(color: TemaApp.textoSecundario, fontSize: 12)),
    );
  }
}

class _ItemActividad extends StatelessWidget {
  const _ItemActividad({required this.actividad});
  final Actividad actividad;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.assignment_outlined, color: TemaApp.azulInstitucional),
      title: Text(actividad.titulo),
      subtitle: Text('${actividad.curso} · ${_etiqueta(actividad.tipo)}'),
      trailing: Text(FormatoFechas.fechaCorta(actividad.fechaEntrega),
          style: const TextStyle(color: TemaApp.textoSecundario)),
    );
  }

  String _etiqueta(TipoActividad tipo) {
    switch (tipo) {
      case TipoActividad.evaluacion:
        return 'Evaluación';
      case TipoActividad.actividad:
        return 'Actividad';
      case TipoActividad.tarea:
        return 'Tarea';
    }
  }
}

class _Contador extends StatelessWidget {
  const _Contador({required this.icono, required this.etiqueta, required this.cantidad});

  final IconData icono;
  final String etiqueta;
  final int cantidad;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: TemaApp.azulClaro, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Icon(icono, color: TemaApp.azulInstitucional),
          const SizedBox(height: 6),
          Text('$cantidad',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: TemaApp.azulInstitucional)),
          Text(etiqueta,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: TemaApp.textoSecundario)),
        ],
      ),
    );
  }
}

class _ErrorEstado extends StatelessWidget {
  const _ErrorEstado({required this.mensaje, required this.onReintentar});
  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Text(mensaje, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: onReintentar, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
        ],
      ),
    );
  }
}
