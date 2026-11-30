import 'package:flutter/material.dart';
import 'package:synkra_app/main.dart'; // themeNotifier
import 'package:synkra_app/models/profesor.dart';
import 'package:synkra_app/models/sesion_horario.dart';
import 'package:synkra_app/services/api_client.dart';
import 'package:synkra_app/services/auth_service.dart';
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
    await AuthService.instance.logout();
    _goToLogin();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = _profesor;

    // Determina si es un tema oscuro
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // TODO esto habra que pedirselo a la API
    final String? userFotoUrl = 'assets/profesora_ejemplo.jpg';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Perfil",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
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
              actions: [
                TextButton(onPressed: _load, child: const Text('Reintentar')),
              ],
            ),
          Expanded(
            child: p == null
                ? const SizedBox.shrink()
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            ClipOval(
                              child: SizedBox(
                                width: 150,
                                height: 150,
                                child: FadeInImage(
                                  placeholder: const AssetImage(
                                      'assets/placeholder_profesor.png'),
                                  // TODO luego sera un NetworkImage, no un AssetImage
                                  image: (userFotoUrl != null &&
                                          userFotoUrl.isNotEmpty)
                                      ? AssetImage(userFotoUrl)
                                          as ImageProvider
                                      : const AssetImage(
                                          'assets/placeholder_profesor.png'),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: () {
                                  // TODO
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.indigoAccent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.edit,
                                    size: 20,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          p.nombreCompleto,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _Field(label: 'Email', value: p.email),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            // La API nunca devuelve la contraseña
                            const Expanded(
                              child: _Field(
                                label: 'Contraseña',
                                value: '••••••••',
                              ),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.indigoAccent,
                              ),
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (BuildContext context) {
                                    return const PasswordDialogBox();
                                  },
                                );
                              },
                              child: const Text(
                                'Cambiar',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _Field(
                                label: 'Tema actual',
                                value: isDarkMode ? 'Oscuro' : 'Claro',
                              ),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.indigoAccent,
                              ),
                              onPressed: () {
                                // Notifica a main que el tema ha cambiado para que aplique el cambio globalmente
                                themeNotifier.value =
                                    themeNotifier.value == ThemeMode.dark
                                        ? ThemeMode.light
                                        : ThemeMode.dark;

                                // TODO realmente en un futuro podria quedar mejor tener un tema preferido
                              },
                              child: const Text(
                                'Cambiar',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _Field(label: 'Cuerpo', value: p.cuerpo),
                            ),
                            Expanded(
                              child: _Field(label: 'Rol', value: p.rol),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _Field(label: 'DNI', value: p.dni),
                            ),
                            Expanded(
                              child: _Field(
                                  label: 'Teléfono', value: p.telefono),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _Field(
                                label: 'Departamento',
                                value: p.departamento,
                              ),
                            ),
                            Expanded(
                              child: _Field(
                                label: 'Especialidad',
                                value: p.especialidad,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _Field(
                          label: 'Dirección',
                          value: [
                            p.direccion,
                            p.codigoPostal?.toString(),
                            p.localidad,
                          ].where((e) => e != null && e.isNotEmpty).join(', '),
                        ),
                        const SizedBox(height: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text("Horario semanal",
                                style: textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            HorarioSemanal(sesiones: _sesiones),
                          ],
                        ),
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

/// Etiqueta + valor. Si el dato no existe en la API se muestra un guion.
class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: textTheme.labelMedium),
        Text(
          (value == null || value!.isEmpty) ? '—' : value!,
          style: textTheme.bodyLarge,
        ),
      ],
    );
  }
}