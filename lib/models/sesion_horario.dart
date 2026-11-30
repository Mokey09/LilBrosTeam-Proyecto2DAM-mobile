class SesionHorario {
  const SesionHorario({
    required this.diaSemana,
    required this.horaInicio,
    required this.codGrupo,
    this.horaFin,
  });

  final int diaSemana;      // 1 = lunes ... 5 = viernes
  final String horaInicio;  // "08:30"
  final String? horaFin;    // "09:25" (la API la envía, pero puede venir vacía)
  final String codGrupo;

  factory SesionHorario.fromJson(Map<String, dynamic> json) {
    return SesionHorario(
      diaSemana: json['diaSemana'] as int,
      // La API manda "08:30:00"; nos quedamos con "08:30"
      horaInicio: _hhmm(json['horaInicio'] as String),
      horaFin: json['horaFin'] == null ? null : _hhmm(json['horaFin'] as String),
      codGrupo: (json['codGrupo'] as String?) ?? '—',
    );
  }

  static String _hhmm(String hora) =>
      hora.length >= 5 ? hora.substring(0, 5) : hora;
}
