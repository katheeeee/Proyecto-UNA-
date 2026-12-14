import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/tema.dart';
import '../../auth/providers/auth_provider.dart';
import '../datos/rutas_transporte.dart';
import '../modelos/destino_interprovincial.dart';
import '../modelos/ruta_transporte.dart';
import '../providers/transporte_provider.dart';
import 'admin_destinos_screen.dart';
import 'recordatorios_transporte_screen.dart';

class TransporteScreen extends StatefulWidget {
  const TransporteScreen({super.key});

  @override
  State<TransporteScreen> createState() => _TransporteScreenState();
}

class _TransporteScreenState extends State<TransporteScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TransporteProvider>().cargarInterprovincial();
    });
  }

  @override
  Widget build(BuildContext context) {
    final esGestor =
        context.watch<AuthProvider>().usuario?.puedeGestionar('transporte') ??
        false;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Transporte universitario'),
          actions: [
            if (esGestor)
              IconButton(
                tooltip: 'Administrar destinos',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AdminDestinosScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Bus urbano'),
              Tab(text: 'Bus interprovincial'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_BusUrbanoTab(), _BusInterprovincialTab()],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const RecordatoriosTransporteScreen(),
              ),
            );
          },
          icon: const Icon(Icons.notifications_active_outlined),
          label: const Text('Recordarme'),
        ),
      ),
    );
  }
}

class _BusUrbanoTab extends StatefulWidget {
  const _BusUrbanoTab();

  @override
  State<_BusUrbanoTab> createState() => _BusUrbanoTabState();
}

class _BusUrbanoTabState extends State<_BusUrbanoTab> {
  static const LatLng _campusUnap = LatLng(-15.82435, -70.01573);

  final MapController _mapController = MapController();
  String? _rutaSeleccionadaId;
  ParaderoTransporte? _paraderoSeleccionado;
  bool _mostrarBarra = true;
  bool _mapaListo = false;

  RutaTransporte? get _rutaSeleccionada {
    for (final ruta in rutasTransporte) {
      if (ruta.id == _rutaSeleccionadaId) return ruta;
    }
    return null;
  }

  void _seleccionarRuta(RutaTransporte ruta) {
    setState(() {
      _rutaSeleccionadaId = ruta.id;
      _paraderoSeleccionado = null;
    });
    if (!_mapaListo || ruta.puntos.isEmpty) return;
    final puntos = ruta.puntos
        .map((p) => LatLng(p.latitud, p.longitud))
        .toList();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapaListo) return;
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: puntos,
          padding: const EdgeInsets.fromLTRB(80, 120, 40, 180),
        ),
      );
    });
  }

  void _seleccionarParadero(ParaderoTransporte paradero) {
    setState(() {
      _paraderoSeleccionado = paradero;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ruta = _rutaSeleccionada;
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _campusUnap,
            initialZoom: 15.5,
            minZoom: 3,
            maxZoom: 19,
            onMapReady: () {
              _mapaListo = true;
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'pe.edu.una.integrante_1',
            ),
            if (ruta != null && ruta.puntos.isNotEmpty)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: ruta.puntos
                        .map((p) => LatLng(p.latitud, p.longitud))
                        .toList(),
                    color: Color(ruta.color),
                    strokeWidth: 5,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                const Marker(
                  point: _campusUnap,
                  width: 110,
                  height: 76,
                  child: _MarcadorCampus(),
                ),
                if (ruta != null)
                  ...ruta.paraderos.map(
                    (p) => Marker(
                      point: LatLng(p.punto.latitud, p.punto.longitud),
                      width: 34,
                      height: 34,
                      child: GestureDetector(
                        onTap: () => _seleccionarParadero(p),
                        child: _MarcadorParadero(
                          orden: p.orden,
                          color: Color(ruta.color),
                          seleccionado: _paraderoSeleccionado?.orden == p.orden,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            ExpandableAttributionLayer(
              expandedBuilder: (context) =>
                  const Text('© OpenStreetMap contributors'),
            ),
          ],
        ),
        Positioned(
          left: 12,
          top: 16,
          child: _BarraRutas(
            visible: _mostrarBarra,
            rutas: rutasTransporte,
            rutaSeleccionadaId: _rutaSeleccionadaId,
            onToggle: () {
              setState(() {
                _mostrarBarra = !_mostrarBarra;
              });
            },
            onSeleccionar: _seleccionarRuta,
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 16,
          child: _TarjetaInferior(ruta: ruta, paradero: _paraderoSeleccionado),
        ),
      ],
    );
  }
}

class _BusInterprovincialTab extends StatelessWidget {
  const _BusInterprovincialTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransporteProvider>();
    final data = provider.interprovincial;

    if (provider.cargando && data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(provider.error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () =>
                    context.read<TransporteProvider>().cargarInterprovincial(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    final destinos = data?.destinos ?? const <DestinoInterprovincial>[];
    final contacto = data?.contacto ?? 'transporte@unap.edu.pe';

    return RefreshIndicator(
      onRefresh: () =>
          context.read<TransporteProvider>().cargarInterprovincial(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: TemaApp.azulInstitucional.withValues(
                            alpha: 0.08,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.directions_bus_filled_outlined,
                          color: TemaApp.azulInstitucional,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Bus interprovincial',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Servicio gratuito para estudiantes a provincias. Rutas y horarios sujetos a coordinación.',
                    style: TextStyle(color: TemaApp.textoSecundario),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      final uri = Uri(scheme: 'mailto', path: contacto);
                      await launchUrl(uri);
                    },
                    child: Row(
                      children: [
                        const Icon(
                          Icons.email_outlined,
                          size: 18,
                          color: TemaApp.azulInstitucional,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          contacto,
                          style: const TextStyle(
                            color: TemaApp.azulInstitucional,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Destinos',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (destinos.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No hay destinos registrados por el momento.'),
              ),
            )
          else
            for (final d in destinos) _TarjetaDestino(destino: d),
        ],
      ),
    );
  }
}

class _TarjetaDestino extends StatelessWidget {
  const _TarjetaDestino({required this.destino});
  final DestinoInterprovincial destino;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.location_city_outlined,
                  color: TemaApp.azulInstitucional,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    destino.provincia,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            if (destino.descripcion.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                destino.descripcion,
                style: const TextStyle(color: TemaApp.textoSecundario),
              ),
            ],
            const SizedBox(height: 8),
            _fila(Icons.place_outlined, 'Punto de salida', destino.puntoSalida),
            const SizedBox(height: 4),
            _fila(Icons.schedule_outlined, 'Horario', destino.horarios),
          ],
        ),
      ),
    );
  }

  Widget _fila(IconData icono, String label, String valor) {
    final texto = valor.trim().isEmpty ? 'Por confirmar' : valor;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 16, color: TemaApp.textoSecundario),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label: $texto',
            style: const TextStyle(
              color: TemaApp.textoSecundario,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _BarraRutas extends StatelessWidget {
  const _BarraRutas({
    required this.visible,
    required this.rutas,
    required this.rutaSeleccionadaId,
    required this.onToggle,
    required this.onSeleccionar,
  });

  final bool visible;
  final List<RutaTransporte> rutas;
  final String? rutaSeleccionadaId;
  final VoidCallback onToggle;
  final ValueChanged<RutaTransporte> onSeleccionar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                width: 40,
                height: 36,
                child: Icon(
                  visible ? Icons.chevron_left : Icons.chevron_right,
                  color: TemaApp.azulInstitucional,
                ),
              ),
            ),
            if (visible) ...[
              const SizedBox(height: 4),
              for (final ruta in rutas) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: _BotonRuta(
                    etiqueta: ruta.etiqueta,
                    color: Color(ruta.color),
                    seleccionado: rutaSeleccionadaId == ruta.id,
                    onTap: () => onSeleccionar(ruta),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _BotonRuta extends StatelessWidget {
  const _BotonRuta({
    required this.etiqueta,
    required this.color,
    required this.seleccionado,
    required this.onTap,
  });

  final String etiqueta;
  final Color color;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: seleccionado
              ? Border.all(color: TemaApp.azulInstitucional, width: 3)
              : null,
          boxShadow: seleccionado
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.45),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          etiqueta,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}

class _MarcadorCampus extends StatelessWidget {
  const _MarcadorCampus();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: TemaApp.azulInstitucional,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'Campus UNA',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const Icon(Icons.location_on, color: Color(0xFFD32F2F), size: 34),
      ],
    );
  }
}

class _MarcadorParadero extends StatelessWidget {
  const _MarcadorParadero({
    required this.orden,
    required this.color,
    required this.seleccionado,
  });

  final int orden;
  final Color color;
  final bool seleccionado;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: seleccionado ? color : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        '$orden',
        style: TextStyle(
          color: seleccionado ? Colors.white : color,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _TarjetaInferior extends StatelessWidget {
  const _TarjetaInferior({required this.ruta, required this.paradero});

  final RutaTransporte? ruta;
  final ParaderoTransporte? paradero;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 4,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: ruta == null
              ? const _EstadoVacio(
                  key: ValueKey('vacio'),
                  icono: Icons.directions_bus_outlined,
                  texto: 'Selecciona una ruta para ver su recorrido y paraderos. Bus urbano gratuito (rutas en la ciudad de Puno).',
                )
              : ruta!.puntos.isEmpty
              ? _EstadoVacio(
                  key: ValueKey('sin-datos-${ruta!.id}'),
                  icono: Icons.route_outlined,
                  texto:
                      'Ruta ${ruta!.nombre} (${ruta!.turno}) - ${ruta!.horario}\nSin datos cargados aún para esta ruta.',
                )
              : _DetalleRuta(
                  key: ValueKey('detalle-${ruta!.id}-${paradero?.orden ?? 0}'),
                  ruta: ruta!,
                  paradero: paradero,
                ),
        ),
      ),
    );
  }
}

class _EstadoVacio extends StatelessWidget {
  const _EstadoVacio({super.key, required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, color: TemaApp.azulInstitucional),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(color: TemaApp.textoSecundario),
          ),
        ),
      ],
    );
  }
}

class _DetalleRuta extends StatelessWidget {
  const _DetalleRuta({super.key, required this.ruta, required this.paradero});

  final RutaTransporte ruta;
  final ParaderoTransporte? paradero;

  @override
  Widget build(BuildContext context) {
    final nombreParadero =
        paradero?.nombre ?? 'Toca un paradero para ver su nombre';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: Color(ruta.color),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Ruta ${ruta.nombre} · Turno ${ruta.turno.toLowerCase()}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          ruta.horario,
          style: const TextStyle(color: TemaApp.textoSecundario, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.place_outlined,
              size: 18,
              color: TemaApp.azulInstitucional,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                nombreParadero,
                style: TextStyle(
                  color: paradero == null
                      ? TemaApp.textoSecundario
                      : TemaApp.textoPrincipal,
                  fontWeight: paradero == null
                      ? FontWeight.w400
                      : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
