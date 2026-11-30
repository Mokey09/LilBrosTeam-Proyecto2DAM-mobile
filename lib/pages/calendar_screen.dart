import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:synkra_app/services/api_client.dart';
import 'package:synkra_app/theme/app_theme.dart';
import 'package:synkra_app/theme/calendar_style.dart';
import 'package:synkra_app/widget/nav_bar.dart';
import 'package:table_calendar/table_calendar.dart';
import '/utils/utils.dart';

//https://pub.dev/packages/table_calendar
//https://github.com/aleksanderwozniak/table_calendar/blob/master/example/lib/pages/events_example.dart

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late final ValueNotifier<List<Event>> _selectedEvents;

  // Eventos (días bloqueados) cargados desde la API
  LinkedHashMap<DateTime, List<Event>> _events = LinkedHashMap(
    equals: isSameDay,
    hashCode: getHashCode,
  );
  // Tipo de bloqueo de cada día (ej. "FESTIVO_NACIONAL"), para elegir el color
  LinkedHashMap<DateTime, String> _tipoPorDia = LinkedHashMap(
    equals: isSameDay,
    hashCode: getHashCode,
  );
  bool _loading = true;
  String? _error;

  CalendarFormat _calendarFormat = CalendarFormat.month;
  RangeSelectionMode _rangeSelectionMode = RangeSelectionMode.toggledOff;

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  DateTime? _rangeStart;
  DateTime? _rangeEnd;

  @override
  void initState() {
    super.initState();

    _selectedDay = _focusedDay;
    _selectedEvents = ValueNotifier(_getEventsForDay(_selectedDay!));
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bloqueos = await ApiClient.instance.bloqueos();
      if (!mounted) return;
      // Si hay varios bloqueos el mismo día, manda el primero
      final tipos = LinkedHashMap<DateTime, String>(
        equals: isSameDay,
        hashCode: getHashCode,
      );
      for (final b in bloqueos) {
        tipos.putIfAbsent(b.fecha, () => b.tipo);
      }
      setState(() {
        _events = eventosDesdeBloqueos(bloqueos);
        _tipoPorDia = tipos;
        _loading = false;
      });
      // Refresca la lista del día seleccionado con los datos nuevos
      if (_selectedDay != null) {
        _selectedEvents.value = _getEventsForDay(_selectedDay!);
      }
    } on UnauthorizedException {
      // Token caducado: de vuelta al login
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        'login_screen',
        (route) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _selectedEvents.dispose();
    super.dispose();
  }

  List<Event> _getEventsForDay(DateTime day) {
    return _events[day] ?? [];
  }

  List<Event> _getEventsForRange(DateTime start, DateTime end) {
    final days = daysInRange(start, end);

    return [
      for (final d in days) ..._getEventsForDay(d),
    ];
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
        _rangeStart = null;
        _rangeEnd = null;
        _rangeSelectionMode = RangeSelectionMode.toggledOff;
      });

      _selectedEvents.value = _getEventsForDay(selectedDay);
    }
  }

  void _onRangeSelected(DateTime? start, DateTime? end, DateTime focusedDay) {
    setState(() {
      _selectedDay = null;
      _focusedDay = focusedDay;
      _rangeStart = start;
      _rangeEnd = end;
      _rangeSelectionMode = RangeSelectionMode.toggledOn;
    });

    if (start != null && end != null) {
      _selectedEvents.value = _getEventsForRange(start, end);
    } else if (start != null) {
      _selectedEvents.value = _getEventsForDay(start);
    } else if (end != null) {
      _selectedEvents.value = _getEventsForDay(end);
    }
  }

  // Recibe Bloqueo.tipo tal cual llega de la API (ej. "FESTIVO_NACIONAL").
  // Mismos tonos de siempre (ámbar, verde, rojo, morado, rosa, gris), pero los
  // verdes, rojos, rosas y grises son un punto más profundos para que el número
  // en blanco se lea bien (antes: 2,7:1 a 3,7:1; ahora más de 5:1).
  Color _colorBasedType(String? tipo) {
    switch (tipo?.toUpperCase()) {
      case "FESTIVO_NACIONAL":
      case "FESTIVO_AUTONOMICO":
      case "FESTIVO_LOCAL":
        return AppColors.accent;
      case "VACACIONES":
        return const Color(0xFF2E7D32);
      case "DIA_NO_LECTIVO":
        return const Color(0xFFC62828);
      case "EVALUACION":
      case "PERIODO_EXAMENES":
        return Colors.deepPurple;
      case "OTRO":
        return const Color(0xFFC2185B);
      default:
        return const Color(0xFF616161);
    }
  }

  // Etiqueta de la leyenda para cada grupo de color. Los tres festivos
  // comparten color, así que comparten etiqueta.
  String _etiquetaTipo(String tipo) {
    switch (tipo.toUpperCase()) {
      case "FESTIVO_NACIONAL":
      case "FESTIVO_AUTONOMICO":
      case "FESTIVO_LOCAL":
        return 'Festivo';
      case "EVALUACION":
      case "PERIODO_EXAMENES":
        return 'Evaluación / exámenes';
      default:
        final t = tipo.replaceAll('_', ' ').toLowerCase();
        return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
    }
  }

  // Blanco o casi negro, el que más contraste dé sobre [fondo].
  Color _textoSobre(Color fondo) {
    final l = fondo.computeLuminance();
    final conBlanco = 1.05 / (l + 0.05);
    final conNegro = (l + 0.05) / 0.05;
    return conBlanco >= conNegro ? Colors.white : AppColors.onAccent;
  }

  Color _colorForDay(DateTime day) => _colorBasedType(_tipoPorDia[day]);

  // ---------------------------------------------------------------------------
  // Barras continuas para días bloqueados consecutivos
  // ---------------------------------------------------------------------------

  bool _hasEvents(DateTime day) => _getEventsForDay(day).isNotEmpty;

  // Días naturales contiguos (los fines de semana también cuentan)
  DateTime _prevDay(DateTime day) => day.subtract(const Duration(days: 1));
  DateTime _nextDay(DateTime day) => day.add(const Duration(days: 1));

  // Devuelve null si el día no está bloqueado (así table_calendar usa su
  // aspecto por defecto). Si está bloqueado, dibuja la "píldora" y la une con
  // los vecinos bloqueados.
  // Con outsideDaysVisible: true los días de otros meses siempre se ven,
  // así que el vecino cuenta aunque sea del mes anterior/siguiente.
  // Solo se une con vecinos bloqueados del mismo color (mismo tipo o tipos
  // que comparten color, como los tres festivos).
  bool _neighborBlocked(DateTime day, DateTime neighbor) {
    return _hasEvents(neighbor) && _colorForDay(neighbor) == _colorForDay(day);
  }

  Widget? _buildBlockedDay(
    DateTime day, {
    bool selected = false,
    bool outside = false,
  }) {
    if (!_hasEvents(day)) return null;

    final prev = _neighborBlocked(day, _prevDay(day));
    final next = _neighborBlocked(day, _nextDay(day));

    // Lunes (inicio de fila) y domingo (final de fila): la barra se corta ahí
    // porque el vecino queda en otra fila.
    final joinLeft = prev && day.weekday != DateTime.monday;
    final joinRight = next && day.weekday != DateTime.sunday;

    const r = Radius.circular(100);

    final cs = Theme.of(context).colorScheme;
    Color color = _colorForDay(day);
    Color textoColor = _textoSobre(color);
    if (selected) {
      // El día seleccionado se ve más oscuro para distinguirlo dentro de la barra
      color = HSLColor.fromColor(color).withLightness(0.25).toColor();
      textoColor = _textoSobre(color);
    }
    if (outside) {
      // Días del mes anterior/siguiente: mismo color pero más suave, con el
      // número en el color normal del texto para que se siga leyendo
      color = color.withAlpha(70);
      textoColor = cs.onSurface;
    }

    return Container(
      margin: EdgeInsets.only(
        top: 6.0,
        bottom: 6.0,
        left: joinLeft ? 0 : 6.0,
        right: joinRight ? 0 : 6.0,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.horizontal(
          left: joinLeft ? Radius.zero : r,
          right: joinRight ? Radius.zero : r,
        ),
      ),
      child: Text(
        '${day.day}',
        style: TextStyle(
          fontSize: 16,
          color: textoColor,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Cabecera de la lista: "Viernes 4 de diciembre" / "Rango seleccionado"
  String _tituloLista() {
    final dia = _selectedDay;
    if (dia == null) return 'Rango seleccionado';
    final texto = DateFormat("EEEE d 'de' MMMM", 'es_ES').format(dia);
    return texto[0].toUpperCase() + texto.substring(1);
  }

  // Leyenda: qué significa cada color (antes no había y había que adivinarlo)
  Widget _leyenda() {
    final cs = Theme.of(context).colorScheme;
    final porEtiqueta = <String, Color>{};
    for (final tipo in _tipoPorDia.values) {
      porEtiqueta.putIfAbsent(_etiquetaTipo(tipo), () => _colorBasedType(tipo));
    }
    if (porEtiqueta.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Wrap(
        spacing: 16,
        runSpacing: 6,
        children: [
          for (final e in porEtiqueta.entries)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: e.value,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  e.key,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: cs.onSurface),
                ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendario escolar'),
        actions: [
          IconButton(
            tooltip: 'Recargar',
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _loadEvents,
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
                TextButton(
                  onPressed: _loadEvents,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          TableCalendar<Event>(
            // Esto permite que los siguientes textos esten en castellano
            availableCalendarFormats: const {
              CalendarFormat.month: 'Mes',
              CalendarFormat.twoWeeks: '2 semanas',
              CalendarFormat.week: 'Semana',
            },
            // Los textos generales estaran en castellano
            locale: 'es_ES',
            firstDay: kFirstDay,
            lastDay: kLastDay,
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            rangeStartDay: _rangeStart,
            rangeEndDay: _rangeEnd,
            calendarFormat: _calendarFormat,
            rangeSelectionMode: _rangeSelectionMode,
            eventLoader: _getEventsForDay,
            startingDayOfWeek: StartingDayOfWeek.monday,
            // Estilos compartidos (lib/theme/calendar_style.dart)
            daysOfWeekHeight: 28,
            headerStyle: CalendarStyles.header(context),
            daysOfWeekStyle: CalendarStyles.daysOfWeek(context),
            calendarStyle: CalendarStyles.days(context),
            calendarBuilders: CalendarBuilders(
              // Día normal
              defaultBuilder: (context, day, focusedDay) =>
                  _buildBlockedDay(day),
              // Día de hoy (si no está bloqueado devuelve null y se ve el de siempre)
              todayBuilder: (context, day, focusedDay) =>
                  _buildBlockedDay(day),
              // Día seleccionado (si no está bloqueado se ve el de siempre)
              selectedBuilder: (context, day, focusedDay) =>
                  _buildBlockedDay(day, selected: true),
              // Días de otro mes (se ven en "2 semanas" y "Semana"): son los
              // que faltaban para que la barra continúe al cambiar de mes
              outsideBuilder: (context, day, focusedDay) =>
                  _buildBlockedDay(day, outside: true),
            ),
            onDaySelected: _onDaySelected,
            onRangeSelected: _onRangeSelected,
            onFormatChanged: (format) {
              if (_calendarFormat != format) {
                setState(() {
                  _calendarFormat = format;
                });
              }
            },
            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
            },
          ),
          _leyenda(),
          const SizedBox(height: 12.0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(_tituloLista(), style: textTheme.titleMedium),
            ),
          ),
          const SizedBox(height: 4.0),
          Expanded(
            child: ValueListenableBuilder<List<Event>>(
              valueListenable: _selectedEvents,
              builder: (context, value, _) {
                if (value.isEmpty) {
                  return Center(
                    child: Text(
                      'No hay eventos este día',
                      style: textTheme.bodyLarge
                          ?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: value.length,
                  itemBuilder: (context, index) {
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 4.0,
                      ),
                      child: ListTile(
                        minVerticalPadding: 12,
                        title: Text(
                          '${value[index]}',
                          style: textTheme.bodyLarge,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavBar(currentIndex: 1),
    );
  }
}