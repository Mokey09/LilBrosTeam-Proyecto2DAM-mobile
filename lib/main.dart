import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
// 1. Importa la librería intl para la localización de fechas
import 'package:intl/date_symbol_data_local.dart';
import 'package:synkra_app/pages/auth_gate.dart';
import 'package:synkra_app/pages/calendar_screen.dart';
import 'package:synkra_app/pages/home_screen.dart';
import 'package:synkra_app/pages/solicitud_calendar_screen.dart';
import 'package:synkra_app/theme/app_theme.dart';
import 'pages/login_screen.dart';
import 'pages/user_screen.dart';


// Valor por defecto del tema (el del sistema) y del notifier
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.system);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa los formatos de fecha para español
  await initializeDateFormatting('es_ES', null);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Aqui se escucha si han habido cambios de tema a nivel global
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentThemeMode, child) {
        return MaterialApp(
              // Colores y estilos del centro: ver lib/theme/app_theme.dart TODO que se mantenga en la sesion del usuario el tema elegido (oscuro/claro) y no solo el del sistema
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              // En que tema actual se encuentra (oscuro/claro)
              themeMode: currentThemeMode,
              debugShowCheckedModeBanner: false,
              // Textos del sistema (botones "Atrás", selectores de fecha,
              // lectores de pantalla...) en español
              locale: const Locale('es', 'ES'),
              supportedLocales: const [Locale('es', 'ES')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: HomeScreen(),
              routes: {
                'home_screen': (_) => HomeScreen(),
                'calendar_screen': (_) => CalendarScreen(),
                'solicitud_calendar_screen': (_) => SolicitudCalendarScreen(),
                'user_screen': (_) => UserScreen(),
                'login_screen': (_) => LoginScreen(),
              },
            );
      }
    );
  }
}
