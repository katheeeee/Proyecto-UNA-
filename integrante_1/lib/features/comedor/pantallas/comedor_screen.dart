import 'package:flutter/material.dart';

import 'extraviados_tab.dart';
import 'menu_tab.dart';

class ComedorScreen extends StatelessWidget {
  const ComedorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Comedor'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(icon: Icon(Icons.restaurant_menu), text: 'Menú'),
              Tab(icon: Icon(Icons.search), text: 'Extraviados'),
            ],
          ),
        ),
        body: const TabBarView(children: [MenuTab(), ExtraviadosTab()]),
      ),
    );
  }
}
