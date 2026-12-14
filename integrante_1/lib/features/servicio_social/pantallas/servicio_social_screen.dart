import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/tema.dart';
import '../../auth/providers/auth_provider.dart';
import '../modelos/servicio_social.dart';
import '../providers/servicio_social_provider.dart';
import 'admin_social_screen.dart';
import '../../medico/pantallas/recordatorios_salud_screen.dart';

class ServicioSocialScreen extends StatefulWidget {
  const ServicioSocialScreen({super.key});

  @override
  State<ServicioSocialScreen> createState() => _ServicioSocialScreenState();
}

class _ServicioSocialScreenState extends State<ServicioSocialScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ServicioSocialProvider>().cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServicioSocialProvider>();
    final servicio = provider.servicio;
    final esGestor =
        context.watch<AuthProvider>().usuario?.puedeGestionar('social') ??
        false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Servicio social'),
        actions: [
          if (esGestor)
            IconButton(
              tooltip: 'Administrar servicio social',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AdminSocialScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.edit_outlined),
            ),
          IconButton(
            onPressed: provider.cargando
                ? null
                : () => context.read<ServicioSocialProvider>().cargar(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(context, provider, servicio),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ServicioSocialProvider provider,
    ServicioSocialInfo? servicio,
  ) {
    if (provider.cargando && servicio == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && servicio == null) {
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
                    context.read<ServicioSocialProvider>().cargar(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (servicio == null) {
      return const Center(
        child: Text('No hay información del servicio social.'),
      );
    }

    final abierto = provider.estaAbiertoAhora;
    return RefreshIndicator(
      onRefresh: () => context.read<ServicioSocialProvider>().cargar(),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                          Icons.volunteer_activism_outlined,
                          color: TemaApp.azulInstitucional,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              servicio.nombre,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _chipEstado(abierto),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (servicio.descripcion.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      servicio.descripcion,
                      style: const TextStyle(color: TemaApp.textoSecundario),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _filaInfo(Icons.place_outlined, servicio.ubicacion),
                  const SizedBox(height: 8),
                  _filaInfo(
                    Icons.schedule_outlined,
                    provider.horarioGeneralTexto,
                  ),
                  const SizedBox(height: 8),
                  _filaInfo(Icons.email_outlined, servicio.correo),
                  const SizedBox(height: 8),
                  _filaInfo(Icons.phone_outlined, servicio.telefono),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: servicio.telefono.isEmpty
                              ? null
                              : () => _llamar(servicio.telefono),
                          icon: const Icon(Icons.call),
                          label: const Text('Llamar'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: servicio.correo.isEmpty
                              ? null
                              : () => _correo(servicio.correo),
                          icon: const Icon(Icons.mail_outline),
                          label: const Text('Correo'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _abrirMapa(context, servicio),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Cómo llegar'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const RecordatoriosSaludScreen(
                    servicio: 'social',
                    nombreServicio: 'Servicio social',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Mis recordatorios'),
          ),
          const SizedBox(height: 8),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Puedes crear recordatorios puntuales o semanales dentro del horario de atención (lunes a viernes, 07:30 a 14:30).',
                style: TextStyle(color: TemaApp.textoSecundario),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipEstado(bool abierto) {
    final color = abierto ? const Color(0xFF059669) : const Color(0xFFDC2626);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        abierto ? 'Abierto ahora' : 'Cerrado',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _filaInfo(IconData icono, String texto) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 18, color: TemaApp.textoSecundario),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(color: TemaApp.textoSecundario),
          ),
        ),
      ],
    );
  }

  Future<void> _llamar(String telefono) async {
    final uri = Uri(scheme: 'tel', path: telefono.replaceAll(' ', ''));
    if (!await launchUrl(uri) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el marcador.')),
      );
    }
  }

  Future<void> _correo(String correo) async {
    final uri = Uri(scheme: 'mailto', path: correo);
    if (!await launchUrl(uri) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el correo.')),
      );
    }
  }

  void _abrirMapa(BuildContext context, ServicioSocialInfo servicio) {
    if (servicio.latitud == null || servicio.longitud == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ubicación pendiente de confirmar.')),
      );
      return;
    }
    final destino = LatLng(servicio.latitud!, servicio.longitud!);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            _MapaSocialScreen(nombre: servicio.nombre, destino: destino),
      ),
    );
  }
}

class _MapaSocialScreen extends StatelessWidget {
  const _MapaSocialScreen({required this.nombre, required this.destino});
  final String nombre;
  final LatLng destino;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cómo llegar')),
      body: FlutterMap(
        options: MapOptions(initialCenter: destino, initialZoom: 16.5),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'pe.edu.una.integrante_1',
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: destino,
                width: 48,
                height: 48,
                child: const Icon(
                  Icons.location_on,
                  color: Color(0xFFDC2626),
                  size: 42,
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            nombre,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
