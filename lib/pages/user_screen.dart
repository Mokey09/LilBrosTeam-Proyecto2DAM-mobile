import 'package:flutter/material.dart';
import 'package:synkra_app/main.dart'; // themeNotifier
import 'package:synkra_app/models/profesor.dart';
import 'package:synkra_app/models/sesion_horario.dart';
import 'package:synkra_app/services/api_client.dart';
import 'package:synkra_app/services/auth_service.dart';
import 'package:synkra_app/theme/app_theme.dart';
import 'package:synkra_app/widget/horario_semanal.dart';
import 'package:synkra_app/widget/nav_bar.dart';
import 'package:synkra_app/widget/password_change_box.dart';

class UserScreen extends StatefulWidget {
  const UserScreen({super.key});

  @override
  State<UserScreen> createState() => _UserScreenState();
}

class _UserScreenState extends State<UserScreen> {
  // Se muestra al instante lo que ya se cargó en el login y se refresca desde la API
  Profesor? _profesor = AuthService.instance.profesor;
  bool _loading = true;
  String? _error;
  List<SesionHorario> _sesiones = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profesor = await ApiClient.instance.me();
      AuthService.instance.profesor = profesor;

      // El horario es secundario: si falla, el perfil se muestra igualmente
      var sesiones = _sesiones;
      final dni = profesor.dni;
      if (dni != null && dni.isNotEmpty) {
        try {
          sesiones = await ApiClient.instance.sesionesProfesor(dni);
        } on UnauthorizedException {
          rethrow; // lo recoge el catch de abajo y manda al login
        } on ApiException catch (e) {
          debugPrint('Horario: ${e.message} (${e.statusCode})');
        }
      }

      if (!mounted) return;
      setState(() {
        _profesor = profesor;
        _sesiones = sesiones;
        _loading = false;
      });
    } on UnauthorizedException {
      _goToLogin();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _goToLogin() {
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('login_screen', (r) => false);
  }

  Future<void> _logout() async {
    // Confirmación: el icono de la barra es pequeño y fácil de pulsar sin querer
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Quieres cerrar la sesión en este dispositivo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    await AuthService.instance.logout();
    _goToLogin();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final p = _profesor;

    // TODO esto habra que pedirselo a la API
    final String? userFotoUrl = 'assets/profesora_ejemplo.jpg';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            MaterialBanner(
              content: Text(_error!),
              leading: Icon(Icons.error_outline, color: cs.onErrorContainer),
              actions: [
                TextButton(onPressed: _load, child: const Text('Reintentar')),
              ],
            ),
          Expanded(
            child: p == null
                ? const SizedBox.shrink()
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // --- Cabecera: foto + nombre + rol ---
                        // TODO botón para cambiar la foto: se quitó el icono del
                        // lápiz porque no hacía nada; volver a ponerlo (con un
                        // área táctil de 48 dp) cuando exista la subida de foto.
                        Center(
                          child: ClipOval(
                            child: SizedBox(
                              width: 120,
                              height: 120,
                              child: FadeInImage(
                                placeholder: const AssetImage(
                                    'assets/placeholder_profesor.png'),
                                // TODO luego sera un NetworkImage, no un AssetImage
                                image: (userFotoUrl != null &&
                                        userFotoUrl.isNotEmpty)
                                    ? AssetImage(userFotoUrl) as ImageProvider
                                    : const AssetImage(
                                        'assets/placeholder_profesor.png'),
                                fit: BoxFit.cover,
                                imageSemanticLabel: 'Foto de perfil',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          p.nombreCompleto,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.headlineSmall,
                        ),
                        if (p.rol.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            p.rol,
                            textAlign: TextAlign.center,
                            style: textTheme.bodyLarge
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                        const SizedBox(height: 20),

                        // --- Cuenta ---
                        _Section(
                          title: 'Cuenta',
                          icon: Icons.account_circle_outlined,
                          children: [
                            _Field(label: 'Email', value: p.email),
                            const SizedBox(height: 14),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                // La API nunca devuelve la contraseña
                                const Expanded(
                                  child: _Field(
                                    label: 'Contraseña',
                                    value: '••••••••',
                                    semanticsValue: 'oculta',
                                  ),
                                ),
                                const SizedBox(width: 12),
                                OutlinedButton(
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (BuildContext context) {
                                        return const PasswordDialogBox();
                                      },
                                    );
                                  },
                                  child: const Text('Cambiar'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // --- Apariencia ---
                        _Section(
                          title: 'Apariencia',
                          icon: Icons.brightness_6_outlined,
                          children: [
                            // Notifica a main que el tema ha cambiado para que
                            // aplique el cambio globalmente. "Sistema" sigue el
                            // modo claro/oscuro del móvil.
                            ValueListenableBuilder<ThemeMode>(
                              valueListenable: themeNotifier,
                              builder: (context, modo, child) {
                                return SegmentedButton<ThemeMode>(
                                  showSelectedIcon: false,
                                  segments: const [
                                    ButtonSegment(
                                      value: ThemeMode.system,
                                      label: Text('Sistema'),
                                    ),
                                    ButtonSegment(
                                      value: ThemeMode.light,
                                      label: Text('Claro'),
                                    ),
                                    ButtonSegment(
                                      value: ThemeMode.dark,
                                      label: Text('Oscuro'),
                                    ),
                                  ],
                                  selected: {modo},
                                  onSelectionChanged: (seleccion) {
                                    themeNotifier.value = seleccion.first;
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // --- Datos profesionales ---
                        _Section(
                          title: 'Datos profesionales',
                          icon: Icons.badge_outlined,
                          children: [
                            _FieldPair(
                              a: _Field(label: 'Cuerpo', value: p.cuerpo),
                              b: _Field(label: 'Rol', value: p.rol),
                            ),
                            const SizedBox(height: 14),
                            _FieldPair(
                              a: _Field(label: 'DNI', value: p.dni),
                              b: _Field(label: 'Teléfono', value: p.telefono),
                            ),
                            const SizedBox(height: 14),
                            _FieldPair(
                              a: _Field(
                                label: 'Departamento',
                                value: p.departamento,
                              ),
                              b: _Field(
                                label: 'Especialidad',
                                value: p.especialidad,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _Field(
                              label: 'Dirección',
                              value: [
                                p.direccion,
                                p.codigoPostal?.toString(),
                                p.localidad,
                              ].where((e) => e != null && e.isNotEmpty).join(', '),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // --- Horario ---
                        Text(
                          'Horario semanal',
                          style: textTheme.titleLarge,
                        ),
                        const SizedBox(height: 10),
                        HorarioSemanal(sesiones: _sesiones),
                      ],
                    ),
                  ),
          ),
        ],
      ),
      // TODO esta barra de navegacion debe ser borrada una vez implementado el
      // TODO sistema de login
      bottomNavigationBar: const NavBar(currentIndex: 2),
    );
  }
}

/// Tarjeta con título e icono que agrupa campos relacionados.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 22, color: AppTheme.brandText(context)),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Dos campos en la misma fila.
class _FieldPair extends StatelessWidget {
  const _FieldPair({required this.a, required this.b});

  final Widget a;
  final Widget b;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 16),
        Expanded(child: b),
      ],
    );
  }
}

/// Etiqueta + valor. Si el dato no existe en la API se muestra un guion
/// (y un lector de pantalla dice "no indicado").
class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value, this.semanticsValue});

  final String label;
  final String? value;
  final String? semanticsValue;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final vacio = value == null || value!.isEmpty;
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: textTheme.labelMedium),
          const SizedBox(height: 2),
          Text(
            vacio ? '—' : value!,
            semanticsLabel: vacio ? 'No indicado' : semanticsValue,
            style: textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
