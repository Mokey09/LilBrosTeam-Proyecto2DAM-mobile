import 'package:flutter/material.dart';
import 'package:synkra_app/models/sesion_horario.dart';

/// Horario del profesor en formato calendario semanal:
/// columnas = días (L-V), filas = franjas horarias, celdas = grupo.
///
/// - Las franjas se calculan a partir de las sesiones recibidas, así que no
///   hay horas "hardcodeadas".
/// - Si entre dos franjas hay un hueco de 15 min o más (p. ej. el recreo) se
///   dibuja una fila fina con la etiqueta "Recreo".
/// - El día de hoy se resalta en la cabecera.
/// - En cada celda se muestra una abreviatura del nombre del grupo (p. ej.
///   "FQ" para "Física y Química"); el nombre completo aparece en la leyenda
///   y al pulsar la sesión.
class HorarioSemanal extends StatelessWidget {
  const HorarioSemanal({super.key, required this.sesiones});

  final List<SesionHorario> sesiones;

  static const _diasCorto = {1: 'Lun', 2: 'Mar', 3: 'Mié', 4: 'Jue', 5: 'Vie'};
  static const _diasLargo = {
    1: 'Lunes',
    2: 'Martes',
    3: 'Miércoles',
    4: 'Jueves',
    5: 'Viernes',
  };

  static const double _anchoHoras = 54;
  static const double _altoFilaBase = 56;
  static const double _altoRecreo = 26;

  // Ámbar corporativo para marcar "hoy" (mismo que el indicador de la NavBar)
  static const _hoyBg = Color(0xFFFFC107);
  static const _hoyFg = Color(0xDD000000);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (sesiones.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        decoration: _marco(cs),
        child: Column(
          children: [
            Icon(
              Icons.event_busy_outlined,
              size: 36,
              color: cs.onSurfaceVariant,
            ),
            const SizedBox(height: 8),
            Text('Sin sesiones asignadas', style: textTheme.bodyLarge),
          ],
        ),
      );
    }

    // --- Datos: franjas (filas) y sesiones por celda -----------------------
    final finPorInicio = <String, String?>{};
    final porCelda = <String, List<SesionHorario>>{};
    for (final s in sesiones) {
      if (!_diasCorto.containsKey(s.diaSemana)) continue; // solo L-V
      finPorInicio[s.horaInicio] ??= s.horaFin;
      porCelda.putIfAbsent('${s.diaSemana}|${s.horaInicio}', () => []).add(s);
    }
    final inicios = finPorInicio.keys.toList()..sort();

    final grupos = (sesiones.map((s) => s.codGrupo).toSet().toList())..sort();

    // Código de grupo -> nombre completo (si la API no lo manda, se usa el código)
    final nombres = {
      for (final s in sesiones)
        if (s.nombreGrupo != null && s.nombreGrupo!.isNotEmpty)
          s.codGrupo: s.nombreGrupo!,
    };
    String etiqueta(String g) => nombres[g] ?? g;

    final oscuro = Theme.of(context).brightness == Brightness.dark;
    Color bgGrupo(String g) =>
        _paleta(oscuro)[grupos.indexOf(g) % _paleta(oscuro).length].$1;
    Color fgGrupo(String g) =>
        _paleta(oscuro)[grupos.indexOf(g) % _paleta(oscuro).length].$2;

    final hoy = DateTime.now().weekday; // 1 = lunes ... 7 = domingo
    final escala = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
    final altoFila = _altoFilaBase * escala;

    // --- Filas ------------------------------------------------------------
    final filas = <Widget>[];
    for (var i = 0; i < inicios.length; i++) {
      final inicio = inicios[i];
      final fin = finPorInicio[inicio];

      filas.add(
        SizedBox(
          height: altoFila,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: _anchoHoras,
                child: _CeldaHora(inicio: inicio, fin: fin),
              ),
              for (final dia in _diasCorto.keys)
                Expanded(
                  child: _CeldaSesion(
                    sesiones: porCelda['$dia|$inicio'] ?? const [],
                    dia: _diasLargo[dia]!,
                    inicio: inicio,
                    fin: fin,
                    esHoy: dia == hoy,
                    bg: bgGrupo,
                    fg: fgGrupo,
                    etiqueta: etiqueta,
                  ),
                ),
            ],
          ),
        ),
      );

      // Hueco entre esta franja y la siguiente (recreo)
      if (fin != null && i + 1 < inicios.length) {
        final hueco = _minutos(inicios[i + 1]) - _minutos(fin);
        if (hueco >= 15) {
          filas.add(
            _FilaRecreo(
              alto: _altoRecreo * escala,
              texto: 'Recreo · $fin – ${inicios[i + 1]}',
            ),
          );
        }
      }
    }

    final totalSesiones = porCelda.values.fold<int>(0, (a, l) => a + l.length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: _marco(cs),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // Cabecera de días
              Container(
                color: cs.surfaceContainerHighest,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const SizedBox(width: _anchoHoras),
                    for (final d in _diasCorto.entries)
                      Expanded(
                        child: _CabeceraDia(
                          corto: d.value,
                          largo: _diasLargo[d.key]!,
                          esHoy: d.key == hoy,
                        ),
                      ),
                  ],
                ),
              ),
              Divider(height: 1, color: cs.outlineVariant),
              ...filas,
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Resumen + leyenda de grupos
        Text(
          '$totalSesiones sesiones a la semana · '
          '${grupos.length} ${grupos.length == 1 ? 'grupo' : 'grupos'}',
          style: textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        if (grupos.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final g in grupos)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: bgGrupo(g),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: fgGrupo(g), width: 1),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${_abreviar(etiqueta(g))} · ${etiqueta(g)}',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ],
    );
  }

  static BoxDecoration _marco(ColorScheme cs) => BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      );

  static int _minutos(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  /// (fondo, texto) por grupo. Siempre se escribe el grupo en la celda, así
  /// que el color es un apoyo y no la única forma de distinguirlos.
  static List<(Color, Color)> _paleta(bool oscuro) => oscuro
      ? const [
          (Color(0xFF2E3A8C), Color(0xFFDDE2FF)), // índigo
          (Color(0xFF5C4600), Color(0xFFFFE9A8)), // ámbar
          (Color(0xFF00574A), Color(0xFFC8F0E4)), // turquesa
          (Color(0xFF7A2A45), Color(0xFFFFD9E2)), // rosa
          (Color(0xFF4A3590), Color(0xFFE3D7FF)), // violeta
          (Color(0xFF1E4F7A), Color(0xFFD6EBFF)), // cielo
        ]
      : const [
          (Color(0xFFDDE2FF), Color(0xFF1A237E)), // índigo
          (Color(0xFFFFE9A8), Color(0xFF4A3800)), // ámbar
          (Color(0xFFC8F0E4), Color(0xFF004D40)), // turquesa
          (Color(0xFFFFD9E2), Color(0xFF7A0F3A)), // rosa
          (Color(0xFFE3D7FF), Color(0xFF3F1D8C)), // violeta
          (Color(0xFFD6EBFF), Color(0xFF0D3B66)), // cielo
        ];
}

/// Abrevia un nombre de grupo para que quepa en una celda:
///   "Física y Química"                      -> "FQ"
///   "Biología y Geología"                   -> "BG"
///   "Educación Física"                      -> "EF"
///   "Inglés"                                -> "Inglés"
///   "Historia"                              -> "Hist."
///   "Proyecto Intermodular de Desarrollo…"  -> "PIDA" (máx. 4 letras)
String _abreviar(String nombre) {
  const ignorar = {
    'y', 'e', 'de', 'del', 'la', 'el', 'los', 'las', 'a', 'en', 'para', 'al',
  };
  final palabras = nombre
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty && !ignorar.contains(p.toLowerCase()))
      .toList();
  if (palabras.isEmpty) return nombre;
  if (palabras.length == 1) {
    final p = palabras.first;
    return p.length <= 6 ? p : '${p.substring(0, 4)}.';
  }
  return palabras.take(4).map((p) => p[0].toUpperCase()).join();
}

class _CabeceraDia extends StatelessWidget {
  const _CabeceraDia({
    required this.corto,
    required this.largo,
    required this.esHoy,
  });

  final String corto;
  final String largo;
  final bool esHoy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: esHoy ? '$largo, hoy' : largo,
      excludeSemantics: true,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: esHoy ? HorarioSemanal._hoyBg : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              corto,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: esHoy ? HorarioSemanal._hoyFg : cs.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CeldaHora extends StatelessWidget {
  const _CeldaHora({required this.inicio, required this.fin});

  final String inicio;
  final String? fin;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: fin == null ? 'A las $inicio' : 'De $inicio a $fin',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                inicio,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              if (fin != null)
                Text(
                  fin!,
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CeldaSesion extends StatelessWidget {
  const _CeldaSesion({
    required this.sesiones,
    required this.dia,
    required this.inicio,
    required this.fin,
    required this.esHoy,
    required this.bg,
    required this.fg,
    required this.etiqueta,
  });

  final List<SesionHorario> sesiones;
  final String dia;
  final String inicio;
  final String? fin;
  final bool esHoy;
  final Color Function(String grupo) bg;
  final Color Function(String grupo) fg;
  final String Function(String grupo) etiqueta;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    // Celda vacía: solo cuadrícula (y un leve tono si es la columna de hoy)
    if (sesiones.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: esHoy ? HorarioSemanal._hoyBg.withValues(alpha: 0.10) : null,
          border: Border(
            left: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
            top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
          ),
        ),
      );
    }

    final codigos = sesiones.map((s) => s.codGrupo).toList();
    final principal = codigos.first;
    final rango = fin == null ? inicio : '$inicio a $fin';

    return Container(
      decoration: BoxDecoration(
        color: esHoy ? HorarioSemanal._hoyBg.withValues(alpha: 0.10) : null,
        border: Border(
          left: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
          top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      padding: const EdgeInsets.all(3),
      child: Semantics(
        button: true,
        label: '$dia, $rango, grupo ${codigos.map(etiqueta).join(' y ')}',
        excludeSemantics: true,
        child: Material(
          color: bg(principal),
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _mostrarDetalle(context, codigos),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    codigos.map((c) => _abreviar(etiqueta(c))).join('\n'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: fg(principal),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _mostrarDetalle(BuildContext context, List<String> codigos) {
    final textTheme = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                codigos.map(etiqueta).join(' · '),
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.today_outlined, size: 20),
                  const SizedBox(width: 8),
                  Text(dia, style: textTheme.bodyLarge),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.schedule_outlined, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    fin == null ? inicio : '$inicio – $fin',
                    style: textTheme.bodyLarge,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaRecreo extends StatelessWidget {
  const _FilaRecreo({required this.alto, required this.texto});

  final double alto;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: alto,
      width: double.infinity,
      color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
      alignment: Alignment.center,
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 12,
          letterSpacing: 0.4,
          color: cs.onSurfaceVariant,
        ),
      ),
    );
  }
}