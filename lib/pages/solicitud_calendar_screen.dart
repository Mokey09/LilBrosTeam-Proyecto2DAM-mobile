import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:synkra_app/pages/solicitud_screen.dart';
import 'package:synkra_app/services/api_client.dart';
import 'package:synkra_app/theme/calendar_style.dart';
import 'package:synkra_app/widget/nav_bar.dart';
import 'package:table_calendar/table_calendar.dart';
import '/utils/utils.dart';

//https://pub.dev/packages/table_calendar
//https://github.com/aleksanderwozniak/table_calendar/blob/master/example/lib/pages/events_example.dart

class SolicitudCalendarScreen extends StatefulWidget {
  const SolicitudCalendarScreen({super.key});

  @override
  State<SolicitudCalendarScreen> createState() => _SolicitudCalendarScreenState();
}

class _SolicitudCalendarScreenState extends State<SolicitudCalendarScreen> {
  late final ValueNotifier<List<Event>> _selectedEvents;

  // Eventos (días bloqueados) cargados desde la API
  LinkedHashMap<DateTime, List<Event>> _events = LinkedHashMap(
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
      setState(() {
        _events = eventosDesdeBloqueos(bloqueos);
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

  // Cabecera de la lista: "Viernes 4 de diciembre" / "Rango seleccionado"
  String _tituloLista() {
    final dia = _selectedDay;
    if (dia == null) return 'Rango seleccionado';
    final texto = DateFormat("EEEE d 'de' MMMM", 'es_ES').format(dia);
    return texto[0].toUpperCase() + texto.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Solicitudes'),
        actions: [
          IconButton(
            tooltip: 'Recargar',
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _loadEvents,
          ),
          IconButton(
            tooltip: 'Nueva solicitud',
            icon: const Icon(Icons.add),
            onPressed: () {
              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return const SolicitudScreen();
                },
              );
            },
          ),
        ],
        // TODO considerar si poner al lado del titulo los dias restantes que se pueden solicitar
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
            calendarStyle: CalendarStyles.days(
              context,
              markersMaxCount: 1,
              outsideDaysVisible: false,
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
            // TODO aqui se podria extraer un metodo
            enabledDayPredicate: (day) {
              // Comprobar si es fin de semana
              final isWeekend = day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;
              if (isWeekend) return false;

              // Dias bloqueados de la API
              final hasEvents = _getEventsForDay(day).isNotEmpty;

              return !hasEvents;
            },
          ),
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
                      'No hay solicitudes ni eventos este día',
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
      bottomNavigationBar: const NavBar(currentIndex: 1),
    );
  }
}