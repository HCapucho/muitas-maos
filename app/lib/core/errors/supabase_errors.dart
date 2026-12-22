import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_exception.dart';

const _generic =
    'Não foi possível concluir. Verifique sua conexão e tente de novo.';

/// Translates Supabase errors into messages the user can understand.
AppException mapSupabaseError(Object error) {
  if (error is AppException) return error;

  if (error is AuthException) {
    if (error.code == 'email_not_confirmed') {
      return const EmailNotConfirmedException();
    }
    return AppException(switch (error.code) {
      'invalid_credentials' => 'E-mail ou senha incorretos.',
      'user_already_exists' ||
      'email_exists' => 'Já existe uma conta com esse e-mail.',
      'otp_expired' => 'Este link já foi usado ou venceu. Peça um novo.',
      'weak_password' => 'A senha precisa ter pelo menos 8 caracteres.',
      'same_password' => 'A nova senha precisa ser diferente da atual.',
      'email_address_invalid' ||
      'validation_failed' => 'Confira o e-mail digitado.',
      'over_email_send_rate_limit' || 'over_request_rate_limit' =>
        'Muitas tentativas. Espere alguns minutos e tente de novo.',
      _ => _generic,
    });
  }

  if (error is StorageException) {
    return const AppException(
      'Não foi possível enviar ou abrir a foto. Verifique sua conexão e tente '
      'de novo.',
    );
  }

  if (error is PostgrestException) {
    // Messages raised by our database functions are already in Portuguese.
    if (error.code == 'P0001') return AppException(error.message);
    return const AppException(_generic);
  }

  return const AppException(_generic);
}

/// Runs a Supabase call and rethrows any error as [AppException].
Future<T> guardSupabase<T>(Future<T> Function() action) async {
  try {
    return await action();
  } catch (error) {
    throw mapSupabaseError(error);
  }
}
