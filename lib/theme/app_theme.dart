import 'package:flutter/material.dart';

/// Colores del IES Marcos Zaragoza. NO se cambian: son los que ya usaba la app
/// (`Colors.indigoAccent` y `Colors.amber`) reunidos en un solo sitio.
///
/// Antes había dos azules casi iguales repartidos por el código
/// (`0xFF536DFE` en botones/NavBar y `0xFF4F6BFF` en la pantalla de inicio);
/// ahora hay uno solo.
class AppColors {
  AppColors._();

  /// Azul del centro (= Colors.indigoAccent). Se usa para rellenos: botones,
  /// barra de navegación, indicadores...
  static const brand = Color(0xFF536DFE);

  /// Ámbar del centro (= Colors.amber). Acentos y elemento seleccionado.
  static const accent = Color(0xFFFFC107);

  /// Lavanda del centro (la usaba el botón «Calendario escolar»).
  static const lavender = Color(0xFFDDE2FF);

  /// Texto sobre ámbar / lavanda: casi negro (contraste ≥ 9:1).
  static const onAccent = Color(0xDD000000);

  // Fondos neutros que ya tenía la app (antes eran la "semilla" del tema).
  static const surfaceLight = Color(0xFFFAFAFA);
  static const surfaceDark = Color(0xFF171717);

  /// El azul del centro con letra pequeña sobre fondo claro llega a 4,0:1
  /// (el mínimo es 4,5:1). Para TEXTO azul se usa esta versión más profunda
  /// del mismo azul; los rellenos siguen usando [brand] tal cual.
  static const brandTextLight = Color(0xFF3949AB); // 7,4:1 sobre FAFAFA
  static const brandTextDark = Color(0xFFB8C1FF); // 10,3:1 sobre 171717
}

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  /// Color para texto/enlaces con la identidad del centro, según el tema.
  static Color brandText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? AppColors.brandTextDark
          : AppColors.brandTextLight;

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final surface = dark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final brandText = dark ? AppColors.brandTextDark : AppColors.brandTextLight;

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.brand,
      brightness: brightness,
    ).copyWith(
      primary: AppColors.brand,
      onPrimary: Colors.white,
      secondary: AppColors.accent,
      onSecondary: AppColors.onAccent,
      secondaryContainer: AppColors.accent,
      onSecondaryContainer: AppColors.onAccent,
      surface: surface,
      error: dark ? const Color(0xFFFFB4AB) : const Color(0xFFB3261E),
      onError: dark ? const Color(0xFF690005) : Colors.white,
    );

    const radius = 14.0;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: surface,
    );

    // Tamaños mínimos legibles: nada por debajo de 13 sp.
    final textTheme = base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall
          ?.copyWith(fontWeight: FontWeight.w700),
      titleLarge:
          base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      titleMedium:
          base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 15),
      bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 13),
      labelMedium: base.textTheme.labelMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: scheme.onSurfaceVariant,
      ),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      // Botones: 52 dp de alto (mínimo recomendado 48), texto 16 sp en negrita.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brand,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 52),
          shape: shape,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brand,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 52),
          shape: shape,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brandText,
          minimumSize: const Size(64, 52),
          shape: shape,
          side: BorderSide(color: scheme.outline),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brandText,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      // Campos: caja con borde visible (el subrayado fino era difícil de ver).
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF1F1F1F) : Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border(scheme.outline),
        enabledBorder: border(scheme.outline),
        focusedBorder: border(AppColors.brand, 2),
        errorBorder: border(scheme.error),
        focusedErrorBorder: border(scheme.error, 2),
        floatingLabelStyle:
            TextStyle(color: brandText, fontWeight: FontWeight.w600),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 16),
        errorStyle: TextStyle(color: scheme.error, fontSize: 13),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.brand,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.brand,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: dark ? const Color(0xFF1F1F1F) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? const Color(0xFF232323) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape,
      ),
      bannerTheme: MaterialBannerThemeData(
        backgroundColor: scheme.errorContainer,
        contentTextStyle:
            textTheme.bodyMedium?.copyWith(color: scheme.onErrorContainer),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(48, 48),
          selectedBackgroundColor: AppColors.brand,
          selectedForegroundColor: Colors.white,
          foregroundColor: scheme.onSurface,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      // Barra inferior: mismos colores de siempre (azul + indicador ámbar), pero
      // el icono seleccionado va en NEGRO sobre el ámbar (antes blanco: 1,6:1).
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.brand,
        indicatorColor: AppColors.accent,
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 26,
            color: states.contains(WidgetState.selected)
                ? AppColors.onAccent
                : Colors.white,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 14,
            color: Colors.white,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
