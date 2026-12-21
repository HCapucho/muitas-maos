abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? Function(String?) required(String message) =>
      (value) => (value == null || value.trim().isEmpty) ? message : null;

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Informe o e-mail.';
    if (!_email.hasMatch(text)) return 'Confira o e-mail digitado.';
    return null;
  }

  static String? newPassword(String? value) =>
      (value == null || value.length < 8)
      ? 'Use pelo menos 8 caracteres.'
      : null;
}
