import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../core/theme/app_colors.dart';
import '../data/repositories/finca_repository.dart';
import '../data/storage/animal_photo_storage.dart';

class AppTab {
  final String label;
  final IconData icon;
  final String path;

  const AppTab(this.label, this.icon, this.path);
}

const _tabs = [
  AppTab('Inicio', Icons.dashboard, '/dashboard'),
  AppTab('Animales', Icons.pets, '/animales'),
  AppTab('Leche', Icons.water_drop, '/produccion'),
  AppTab('Vacunas', Icons.medical_services, '/vacunas'),
  AppTab('Finanzas', Icons.attach_money, '/finanzas'),
];

class AppShell extends StatelessWidget {
  final String path;
  final Widget child;

  const AppShell({super.key, required this.path, required this.child});

  int get _selectedIndex {
    return _tabs.indexWhere(
      (tab) => path == tab.path || path.startsWith('${tab.path}/'),
    );
  }

  String get _title {
    final index = _selectedIndex;
    return index < 0 ? _tabs.first.label : _tabs[index].label;
  }

  void _navegar(BuildContext context, int index) {
    context.go(_tabs[index].path);
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    final auth = context.read<AuthController>();
    final fincas = context.read<FincaRepository>();
    final photos = context.read<AnimalPhotoStorage>();
    await auth.signOut();
    fincas.clear();
    photos.clearCache();
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final expanded = ancho >= 600;
    final selected = _selectedIndex;

    final appBar = AppBar(
      title: Text(_title, style: const TextStyle(fontWeight: FontWeight.bold)),
      actions: [
        Consumer<AuthController>(
          builder: (context, auth, _) {
            return IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: auth.isLoading ? null : () => _cerrarSesion(context),
              icon: auth.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.logout),
            );
          },
        ),
      ],
    );

    if (expanded) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: Colors.white,
              selectedIndex: selected < 0 ? null : selected,
              onDestinationSelected: (index) => _navegar(context, index),
              labelType: NavigationRailLabelType.all,
              leading: const SizedBox(height: 12),
              destinations: [
                for (final tab in _tabs)
                  NavigationRailDestination(
                    icon: Icon(tab.icon),
                    label: Text(tab.label),
                  ),
              ],
            ),
            Expanded(
              child: Scaffold(appBar: appBar, body: child),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: child,
      bottomNavigationBar: _BottomBar(
        selectedIndex: selected,
        onSelected: (index) => _navegar(context, index),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _BottomBar({required this.selectedIndex, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 80,
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: _BottomItem(
                    tab: _tabs[i],
                    selected: selectedIndex == i,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  const _BottomItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.orange : AppColors.textSecondary;
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
            decoration: BoxDecoration(
              color: selected ? AppColors.orangePale : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(tab.icon, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            tab.label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
