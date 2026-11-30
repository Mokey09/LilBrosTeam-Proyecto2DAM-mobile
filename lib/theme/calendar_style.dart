import 'package:flutter/material.dart';
import 'package:synkra_app/theme/app_theme.dart';
import 'package:table_calendar/table_calendar.dart';

/// Estilos compartidos por las dos pantallas con calendario
/// (calendario escolar y solicitudes). Antes estaban duplicados y los textos
/// de los días de la semana / fin de semana usaban grises fijos que en modo
/// oscuro apenas se leían.
class CalendarStyles {
  CalendarStyles._();

  static HeaderStyle header(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return HeaderStyle(
      formatButtonVisible: true,
      titleCentered: false,
      titleTextStyle: Theme.of(context).textTheme.titleMedium!,
      leftChevronIcon: Icon(Icons.chevron_left, color: cs.onSurface),
      rightChevronIcon: Icon(Icons.chevron_right, color: cs.onSurface),
      formatButtonDecoration: BoxDecoration(
        border: Border.all(color: cs.outline),
        borderRadius: BorderRadius.circular(12.0),
      ),
      formatButtonTextStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
    );
  }

  static DaysOfWeekStyle daysOfWeek(BuildContext context) {
    final style = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return DaysOfWeekStyle(weekdayStyle: style, weekendStyle: style);
  }

  /// [markersMaxCount] y [outsideDaysVisible] cambian entre pantallas.
  static CalendarStyle days(
    BuildContext context, {
    int markersMaxCount = 0,
    bool outsideDaysVisible = true,
  }) {
    final cs = Theme.of(context).colorScheme;
    return CalendarStyle(
      markersMaxCount: markersMaxCount,
      canMarkersOverflow: false,
      outsideDaysVisible: outsideDaysVisible,
      defaultTextStyle: TextStyle(fontSize: 16, color: cs.onSurface),
      weekendTextStyle: TextStyle(fontSize: 16, color: cs.onSurface),
      outsideTextStyle: TextStyle(fontSize: 16, color: cs.onSurfaceVariant),
      disabledTextStyle: TextStyle(
        fontSize: 16,
        color: cs.onSurface.withValues(alpha: 0.38),
      ),
      // Hoy: aro azul del centro (no depende solo del relleno)
      todayDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.brand, width: 2),
      ),
      todayTextStyle: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: cs.onSurface,
      ),
      // Seleccionado: círculo azul del centro con número blanco en negrita
      selectedDecoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.brand,
      ),
      selectedTextStyle: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
      markerDecoration: const BoxDecoration(
        color: AppColors.accent,
        shape: BoxShape.circle,
      ),
    );
  }
}
