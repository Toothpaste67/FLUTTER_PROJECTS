class SolverException implements Exception {
  final String message;
  final String? field;

  const SolverException(this.message, {this.field});

  @override
  String toString() => field != null ? '[$field] $message' : message;
}