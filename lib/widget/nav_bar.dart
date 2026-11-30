import 'package:flutter/material.dart';

//https://api.flutter.dev/flutter/material/NavigationBar-class.html

/// Barra de navegación inferior. Los colores (azul del centro + indicador
/// ámbar) y los tamaños de letra/iconos viven en `AppTheme`
/// (lib/theme/app_theme.dart → navigationBarTheme).
class NavBar extends StatefulWidget {
  // Se necesita saber el indice actual, se pasa por el constructor
  final int currentIndex;

  const NavBar({super.key, required this.currentIndex});

  @override
  State<NavBar> createState() => _NavBarState();
}

class _NavBarState extends State<NavBar> {
  late int currentPageIndex;

  // Estado inicial con el indice actual
  @override
  void initState() {
    super.initState();
    currentPageIndex = widget.currentIndex;
  }

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      selectedIndex: currentPageIndex,
      onDestinationSelected: (int index) {
        // Si es el indice actual, no hacer nada
        if (index == currentPageIndex) return;
        currentPageIndex = index;

        if (currentPageIndex == 0) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            'home_screen',
            (route) => false,
          );
        } else if (currentPageIndex == 1) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            'solicitud_calendar_screen',
            (route) => false,
          );
        } else if (currentPageIndex == 2) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            'user_screen',
            (route) => false,
          );
        }
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Inicio',
        ),
        NavigationDestination(
          icon: Icon(Icons.calendar_month_outlined),
          selectedIcon: Icon(Icons.calendar_month),
          label: 'Calendario',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Perfil',
        ),
      ],
    );
  }
}
