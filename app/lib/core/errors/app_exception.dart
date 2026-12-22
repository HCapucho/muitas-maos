/// Error with a message ready to show to the user (in Portuguese).
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The account exists, but the e-mail was not confirmed yet.
class EmailNotConfirmedException extends AppException {
  const EmailNotConfirmedException()
    : super('Falta confirmar seu e-mail. Abra o link que enviamos para você.');
}
