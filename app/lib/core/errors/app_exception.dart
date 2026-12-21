/// Error with a message ready to show to the user (in Portuguese).
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}
