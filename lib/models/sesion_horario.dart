class SesionHorario {
  const SesionHorario({
    required this.diaSemana,
    required this.horaInicio,
    required this.codGrupo,
    this.horaFin,
    this.nombreGrupo,
  });

  final int diaSemana;
  final String horaInicio;
  final String? horaFin;
  final String codGrupo;
  final String? nombreGrupo; 

  factory SesionHorario.fromJson(Map<String, dynamic> json) {
    final grupo = json['grupoAlumnado'] as Map<String, dynamic>?;
    return SesionHorario(
      diaSemana: json['diaSemana'] as int,
      horaInicio: _hhmm(json['horaInicio'] as String),
      horaFin: json['horaFin'] == null ? null : _hhmm(json['horaFin'] as String),
      codGrupo: (json['codGrupo'] as String?) ?? '—',
      nombreGrupo: grupo?['nombreGrupo'] as String?,
    );
  }

  static String _hhmm(String hora) =>
      hora.length >= 5 ? hora.substring(0, 5) : hora;
}