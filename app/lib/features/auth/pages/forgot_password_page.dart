import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/state/submit_status.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/form_error.dart';
import '../../../core/widgets/submit_button.dart';
import '../cubit/auth_form_cubit.dart';
import '../data/auth_repository.dart';
import '../widgets/auth_scaffold.dart';

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthFormCubit(context.read<AuthRepository>()),
      child: const _ForgotPasswordView(),
    );
  }
}

class _ForgotPasswordView extends StatefulWidget {
  const _ForgotPasswordView();

  @override
  State<_ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<_ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthFormCubit>().sendPasswordReset(_email.text);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthFormCubit, AuthFormState>(
      builder: (context, state) {
        if (state.status == SubmitStatus.success) {
          return AuthScaffold(
            title: 'Confira seu e-mail',
            subtitle:
                'Se existir uma conta com ${_email.text.trim()}, enviamos um '
                'link para criar uma nova senha. Olhe também a caixa de spam.',
            child: OutlinedButton(
              onPressed: () => context.go('/entrar'),
              child: const Text('Voltar para entrar'),
            ),
          );
        }

        return AuthScaffold(
          title: 'Esqueci a senha',
          subtitle:
              'Informe seu e-mail e enviaremos um link para criar uma '
              'nova senha.',
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(labelText: 'E-mail'),
                ),
                const SizedBox(height: 24),
                if (state.errorMessage != null) ...[
                  FormError(state.errorMessage!),
                  const SizedBox(height: 16),
                ],
                SubmitButton(
                  label: 'Enviar link',
                  isLoading: state.isSubmitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.go('/entrar'),
                  child: const Text('Voltar para entrar'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
