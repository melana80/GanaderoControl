class RecordUnavailableException implements Exception {
  const RecordUnavailableException(this.entity);

  final String entity;

  @override
  String toString() =>
      'No se encontró el registro de $entity o no tienes permiso para esta '
      'operación.';
}
