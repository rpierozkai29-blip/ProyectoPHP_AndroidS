/// Filtros globales aplicados a todos los módulos de reportes.
class Filtros {
  final int? periodoId;
  final String? periodoNombre;
  final int? categoriaId;
  final String? categoriaNombre;
  final int? eventoId;
  final String? eventoNombre;

  const Filtros({
    this.periodoId,
    this.periodoNombre,
    this.categoriaId,
    this.categoriaNombre,
    this.eventoId,
    this.eventoNombre,
  });

  static const vacio = Filtros();

  bool get activos =>
      periodoId != null || categoriaId != null || eventoId != null;

  int get cantidad =>
      [periodoId, categoriaId, eventoId].where((e) => e != null).length;

  Map<String, Object?> get query => {
    'periodo_id': periodoId,
    'categoria_id': categoriaId,
    'evento_id': eventoId,
  };

  /// Etiquetas legibles de los filtros activos (para los chips).
  List<String> get etiquetas => [
    if (periodoId != null) periodoNombre ?? 'Periodo $periodoId',
    if (categoriaId != null) 'Cat. ${categoriaNombre ?? categoriaId}',
    if (eventoId != null) eventoNombre ?? 'Evento $eventoId',
  ];

  @override
  bool operator ==(Object other) =>
      other is Filtros &&
      other.periodoId == periodoId &&
      other.categoriaId == categoriaId &&
      other.eventoId == eventoId;

  @override
  int get hashCode => Object.hash(periodoId, categoriaId, eventoId);
}
