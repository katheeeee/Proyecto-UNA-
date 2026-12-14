import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/tema.dart';
import '../../auth/providers/auth_provider.dart';
import '../modelos/comedor.dart';
import '../providers/comedor_provider.dart';

const _dias = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes'];

class MenuTab extends StatefulWidget {
  const MenuTab({super.key});

  @override
  State<MenuTab> createState() => _MenuTabState();
}

class _MenuTabState extends State<MenuTab> {
  late String _dia = DateTime.now().weekday <= 5
      ? _dias[DateTime.now().weekday - 1]
      : _dias[0];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ComedorProvider>().cargarMenu();
    });
  }

  String? _estadoAhora(String comida, Map<String, String> horarios) {
    final ahora = DateTime.now();
    if (ahora.weekday > 5 || _dia != _dias[ahora.weekday - 1]) return null;
    final rango = horarios[comida];
    if (rango == null) return null;
    final partes = rango.split('-');
    if (partes.length != 2) return null;
    final inicio = _minutos(partes[0]);
    final fin = _minutos(partes[1]);
    if (inicio == null || fin == null) return null;
    final actual = ahora.hour * 60 + ahora.minute;
    if (actual >= inicio && actual < fin) return 'Atendiendo ahora';
    return actual < inicio ? 'Aún no abre' : 'Ya cerró';
  }

  int? _minutos(String hhmm) {
    final p = hhmm.split(':');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  String _horarioTexto(String comida, Map<String, String> horarios) {
    final rango = horarios[comida];
    if (rango == null) {
      return comida == 'desayuno'
          ? '6:30 a 9:00 a. m.'
          : '11:30 a. m. a 2:00 p. m.';
    }
    final partes = rango.split('-');
    if (partes.length != 2) return rango;
    return '${_formatoHora(partes[0])} a ${_formatoHora(partes[1])}';
  }

  String _formatoHora(String hhmm) {
    final p = hhmm.split(':');
    if (p.length != 2) return hhmm;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null) return hhmm;
    final sufijo = h < 12 ? 'a. m.' : 'p. m.';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    final mm = m.toString().padLeft(2, '0');
    return '$h12:$mm $sufijo';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ComedorProvider>();
    final esGestor =
        context.watch<AuthProvider>().usuario?.puedeGestionar('comedor') ??
        false;
    if (provider.cargandoMenu && provider.menus.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.errorMenu != null && provider.menus.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(provider.errorMenu!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.read<ComedorProvider>().cargarMenu(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => context.read<ComedorProvider>().cargarMenu(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recordarme el comedor',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Elige un turno. Recibirás aviso 5 minutos antes y al abrir (lunes a viernes).',
                    style: TextStyle(color: TemaApp.textoSecundario),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in const [
                        ('desayuno', 'Desayuno'),
                        ('almuerzo', 'Almuerzo'),
                        ('cena', 'Cena'),
                        ('ninguno', 'Ninguno'),
                      ])
                        ChoiceChip(
                          label: Text(t.$2),
                          selected: provider.preferencia.turno == t.$1,
                          onSelected: (_) => context.read<ComedorProvider>().guardarPreferencia(t.$1),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final d in _dias)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(d),
                      selected: d == _dia,
                      onSelected: (_) => setState(() => _dia = d),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _tarjeta(
            provider,
            'desayuno',
            'Desayuno',
            Icons.free_breakfast,
            const Color(0xFFEA580C),
            esGestor,
          ),
          _tarjeta(
            provider,
            'almuerzo',
            'Almuerzo',
            Icons.lunch_dining,
            const Color(0xFF059669),
            esGestor,
          ),
        ],
      ),
    );
  }

  Future<void> _editarMenu(
    ComedorProvider provider,
    String dia,
    String comida,
    MenuComida? menu,
  ) async {
    final platos = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _EditorMenu(
        dia: dia,
        comida: comida,
        platosIniciales: menu?.platos ?? const [],
      ),
    );
    if (platos == null || !mounted) return;
    final ok = await provider.guardarMenu(
      dia: dia,
      comida: comida,
      platos: platos,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Menú actualizado.'
                : (provider.errorMenu ?? 'No se pudo guardar el menú.'),
          ),
        ),
      );
  }

  Widget _tarjeta(
    ComedorProvider provider,
    String comida,
    String titulo,
    IconData icono,
    Color color,
    bool esGestor,
  ) {
    MenuComida? menu;
    for (final m in provider.menus) {
      if (m.dia == _dia && m.comida == comida) {
        menu = m;
        break;
      }
    }
    final estado = _estadoAhora(comida, provider.horarios);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(icono, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _horarioTexto(comida, provider.horarios),
                        style: const TextStyle(color: TemaApp.textoSecundario),
                      ),
                    ],
                  ),
                ),
                if (esGestor)
                  IconButton(
                    tooltip: 'Editar menú',
                    onPressed: () => _editarMenu(provider, _dia, comida, menu),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                if (estado != null)
                  Chip(
                    label: Text(estado, style: const TextStyle(fontSize: 11)),
                    backgroundColor: estado == 'Atendiendo ahora'
                        ? const Color(0xFFD1FAE5)
                        : Colors.grey.shade200,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const Divider(height: 24),
            if (menu == null)
              const Text('El menú de este día aún no está publicado.')
            else
              for (final plato in menu.platos)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Icon(_iconoPlato(plato), size: 22, color: color),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          plato,
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  IconData _iconoPlato(String plato) {
    final p = plato.toLowerCase();
    const reglas = <String, IconData>{
      'sopa': Icons.soup_kitchen,
      'caldo': Icons.soup_kitchen,
      'crema': Icons.soup_kitchen,
      'avena': Icons.coffee,
      'café': Icons.coffee,
      'cafe': Icons.coffee,
      'leche': Icons.coffee,
      'pan': Icons.bakery_dining,
      'fruta': Icons.apple,
      'refresco': Icons.local_drink,
      'chicha': Icons.local_drink,
      'jugo': Icons.local_drink,
      'mazamorra': Icons.icecream,
      'gelatina': Icons.icecream,
      'postre': Icons.icecream,
      'pescado': Icons.set_meal,
      'ensalada': Icons.eco,
    };
    for (final e in reglas.entries) {
      if (p.contains(e.key)) return e.value;
    }
    return Icons.restaurant;
  }
}

class _EditorMenu extends StatefulWidget {
  const _EditorMenu({
    required this.dia,
    required this.comida,
    required this.platosIniciales,
  });

  final String dia;
  final String comida;
  final List<String> platosIniciales;

  @override
  State<_EditorMenu> createState() => _EditorMenuState();
}

class _EditorMenuState extends State<_EditorMenu> {
  late final TextEditingController _platos;
  String? _error;

  @override
  void initState() {
    super.initState();
    _platos = TextEditingController(text: widget.platosIniciales.join('\n'));
  }

  @override
  void dispose() {
    _platos.dispose();
    super.dispose();
  }

  void _guardar() {
    final lista = _platos.text
        .split('\n')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (lista.isEmpty) {
      setState(() => _error = 'Agrega al menos un plato.');
      return;
    }
    Navigator.pop(context, lista);
  }

  @override
  Widget build(BuildContext context) {
    final nombreComida = widget.comida == 'desayuno' ? 'Desayuno' : 'Almuerzo';
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Menú de $nombreComida · ${widget.dia}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: TemaApp.verdeOscuro,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Escribe un plato por línea.',
              style: TextStyle(color: TemaApp.textoSecundario),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _platos,
              minLines: 4,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Sopa\nSegundo\nPostre',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _guardar,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Guardar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
