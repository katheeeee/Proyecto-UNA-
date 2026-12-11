class Curso {
  const Curso({
    required this.id,
    required this.nombre,
    this.docente = '',
    this.aula = '',
  });

  final int id;
  final String nombre;
  final String docente;
  final String aula;
}
