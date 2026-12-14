import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/tema.dart';
import '../../auth/providers/auth_provider.dart';
import '../modelos/medico.dart';
import '../providers/medico_provider.dart';
import 'admin_medico_screen.dart';
import 'recordatorios_salud_screen.dart';

class MedicoScreen extends StatefulWidget {
  const MedicoScreen({super.key});

  @override
  State<MedicoScreen> createState() => _MedicoScreenState();
}

class _MedicoScreenState extends State<MedicoScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MedicoProvider>().cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MedicoProvider>();
    final servicio = provider.servicio;
    final esGestor =
        context.watch<AuthProvider>().usuario?.puedeGestionar('medico') ??
        false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Servicio médico'),
        actions: [
          if (esGestor)
            IconButton(
              tooltip: 'Administrar servicio médico',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AdminMedicoScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.edit_outlined),
            ),
          IconButton(
            onPressed: provider.cargando
                ? null
                : () => context.read<MedicoProvider>().cargar(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(context, provider, servicio),
    );
  }

  Widget _buildBody(
    BuildContext context,
    MedicoProvider provider,
    ServicioMedicoInfo? servicio,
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
                onPressed: () => context.read<MedicoProvider>().cargar(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (servicio == null) {
      return const Center(
        child: Text('No hay información del servicio médico.'),
      );
    }

    final abierto = provider.estaAbiertoAhora;
    return RefreshIndicator(
      onRefresh: () => context.read<MedicoProvider>().cargar(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _tarjetaInfo(context, provider, servicio, abierto),
          const SizedBox(height: 16),
          Text(
            'Especialidades',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _gridEspecialidades(provider.especialidades),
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
                    servicio: 'medico',
                    nombreServicio: 'Servicio médico',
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
                'Puedes crear recordatorios puntuales o semanales dentro del horario de atención (lunes a viernes, 08:00 a 18:00).',
                style: TextStyle(color: TemaApp.textoSecundario),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaInfo(
    BuildContext context,
    MedicoProvider provider,
    ServicioMedicoInfo servicio,
    bool abierto,
  ) {
    final colorEstado = abierto
        ? const Color(0xFF059669)
        : const Color(0xFFDC2626);
    return Card(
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
                    color: TemaApp.azulInstitucional.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.local_hospital,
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colorEstado.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          abierto ? 'Abierto ahora' : 'Cerrado',
                          style: TextStyle(
                            color: colorEstado,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _filaInfo(Icons.place_outlined, servicio.ubicacion),
            const SizedBox(height: 8),
            _filaInfo(Icons.schedule_outlined, provider.horarioGeneralTexto),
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

  Widget _gridEspecialidades(List<EspecialidadMedica> especialidades) {
    if (especialidades.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Sin especialidades registradas.'),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: especialidades.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.35,
      ),
      itemBuilder: (context, i) {
        final e = especialidades[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _icono(e.icono),
                  color: TemaApp.azulInstitucional,
                  size: 30,
                ),
                const SizedBox(height: 8),
                Text(
                  e.nombre,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _icono(String key) {
    switch (key) {
      case 'dentistry':
        return Icons.medical_services_outlined; // fallback visual dental
      case 'psychology':
        return Icons.psychology_outlined;
      case 'healing':
        return Icons.healing_outlined;
      case 'biotech':
        return Icons.biotech_outlined;
      case 'local_pharmacy':
        return Icons.local_pharmacy_outlined;
      case 'medical_services':
      default:
        return Icons.medical_services_outlined;
    }
  }

  Future<void> _llamar(String telefono) async {
    final uri = Uri(scheme: 'tel', path: telefono.replaceAll(' ', ''));
    if (!await launchUrl(uri)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el marcador.')),
        );
      }
    }
  }

  Future<void> _correo(String correo) async {
    final uri = Uri(scheme: 'mailto', path: correo);
    if (!await launchUrl(uri)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el correo.')),
        );
      }
    }
  }

  void _abrirMapa(BuildContext context, ServicioMedicoInfo servicio) {
    if (servicio.latitud == null || servicio.longitud == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ubicación del hospital pendiente de confirmar.'),
        ),
      );
      return;
    }
    final destino = LatLng(servicio.latitud!, servicio.longitud!);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            _MapaMedicoScreen(nombre: servicio.nombre, destino: destino),
      ),
    );
  }
}

class _MapaMedicoScreen extends StatelessWidget {
  const _MapaMedicoScreen({required this.nombre, required this.destino});
  final String nombre;
  final LatLng destino;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Cómo llegar')),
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
