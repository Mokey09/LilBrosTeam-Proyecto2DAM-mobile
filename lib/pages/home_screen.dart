import 'package:flutter/material.dart';
import 'package:synkra_app/pages/solicitud_calendar_screen.dart';
import 'package:synkra_app/services/auth_service.dart';
import 'package:synkra_app/theme/app_theme.dart';
import 'package:synkra_app/widget/nav_bar.dart';
import 'calendar_screen.dart';
import 'school_info_screen.dart';
import 'user_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.userName, // si es null se usa el profesor autenticado
    this.profileImageUrl, // TODO: foto de perfil del usuario
  });

  final String? userName;
  final String? profileImageUrl;

  void _openProfile(BuildContext context) {
    // TODO: navegar a la pantalla de perfil
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const UserScreen()),
    );
  }

  void _requestDay(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SolicitudCalendarScreen()),
    );
  }

  void _openHistory(BuildContext context) {
    // TODO: navegar al historial de días moscosos
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CalendarScreen()),
    );
  }

  void _openSchoolInfo(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SchoolInfoScreen()),
    );
  }

  void _openCalendar(BuildContext context) {
    // TODO: navegar al calendario escolar
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CalendarScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final oscuro = Theme.of(context).brightness == Brightness.dark;

    final nombre = (userName ?? AuthService.instance.profesor?.nombre ?? '').trim();

    final botones = <Widget>[
      _HomeButton(
        icon: Icons.edit_calendar,
        label: 'Solicitar día moscoso',
        background: AppColors.brand,
        foreground: Colors.white,
        onTap: () => _requestDay(context),
      ),
      _HomeButton(
        icon: Icons.history,
        label: 'Historial de días moscosos',
        background: AppColors.accent,
        foreground: AppColors.onAccent,
        onTap: () => _openHistory(context),
      ),
      _HomeButton(
        icon: Icons.location_city,
        label: 'Datos del centro',
        // Antes era blanco fijo (un bloque blanco en modo oscuro)
        background: oscuro ? const Color(0xFF1F1F1F) : Colors.white,
        foreground: cs.onSurface,
        outlined: true,
        onTap: () => _openSchoolInfo(context),
      ),
      _HomeButton(
        icon: Icons.calendar_month,
        label: 'Calendario escolar',
        background: AppColors.lavender,
        foreground: AppColors.onAccent,
        onTap: () => _openCalendar(context),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 20,
        title: Text(
          nombre.isEmpty ? 'Hola' : 'Hola, $nombre',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Semantics(
              button: true,
              label: 'Ir al perfil',
              excludeSemantics: true,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _openProfile(context),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.brand,
                  ),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.lavender,
                    backgroundImage: profileImageUrl != null
                        ? NetworkImage(profileImageUrl!)
                        : null,
                    child: profileImageUrl == null
                        ? const Icon(Icons.person,
                            color: AppColors.brandTextLight, size: 28)
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Con letra muy grande (accesibilidad) los 4 botones ya no caben en
          // pantalla: se les da una altura mínima y la pantalla pasa a hacer
          // scroll, en vez de cortar el texto.
          final escala = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
          final altoMin = 170.0 * escala;
          const hueco = 14.0;
          final caben = constraints.maxHeight - 28 >= altoMin * 2 + hueco;

          Widget fila(Widget a, Widget b) => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: a),
                  const SizedBox(width: hueco),
                  Expanded(child: b),
                ],
              );

          if (caben) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                children: [
                  Expanded(child: fila(botones[0], botones[1])),
                  const SizedBox(height: hueco),
                  Expanded(child: fila(botones[2], botones[3])),
                ],
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              children: [
                SizedBox(height: altoMin, child: fila(botones[0], botones[1])),
                const SizedBox(height: hueco),
                SizedBox(height: altoMin, child: fila(botones[2], botones[3])),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: const NavBar(currentIndex: 0),
    );
  }
}

class _HomeButton extends StatelessWidget {
  const _HomeButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.outlined = false,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(28);

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: outlined
            ? BorderSide(color: foreground, width: 1.5)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 44, color: foreground),
              // Negrita: el texto blanco sobre el azul del centro cuenta como
              // "texto grande" (22 sp en negrita) y cumple el contraste mínimo.
              Text(
                label,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
