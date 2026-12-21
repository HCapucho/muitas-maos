import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/state/submit_status.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/form_error.dart';
import '../../../core/widgets/submit_button.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_form_cubit.dart';
import '../data/auth_repository.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/password_field.dart';

/// Opened from the "reset password" e-mail link.
class NewPasswordPage extends StatelessWidget {
  const NewPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthFormCubit(context.read<AuthRepository>()),
      child: const _NewPasswordView(),
    );
  }
}

class _NewPasswordView extends StatefulWidget {
  const _NewPasswordView();

  @override
  State<_NewPasswordView> createState() => _NewPasswordViewState();
}

class _NewPasswordViewState extends State<_NewPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthFormCubit>().updatePassword(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthFormCubit, AuthFormState>(
      listenWhen: (previous, current) => current.status == SubmitStatus.success,
      listener: (context, state) {
        context.read<AuthCubit>().passwordSaved();
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Senha alterada.')));
        context.go('/');
      },
      child: AuthScaffold(
        title: 'Nova senha',
        child: AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PasswordField(
                  controller: _password,
                  label: 'Nova senha (mínimo de 8 caracteres)',
                  isNewPassword: true,
                  validator: Validators.newPassword,
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _confirmation,
                  label: 'Repita a nova senha',
                  isNewPassword: true,
                  validator: (value) => value != _password.text
                      ? 'As senhas não são iguais.'
                      : null,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 24),
                BlocBuilder<AuthFormCubit, AuthFormState>(
                  builder: (context, state) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.errorMessage != null) ...[
                        FormError(state.errorMessage!),
                        const SizedBox(height: 16),
                      ],
                      SubmitButton(
                        label: 'Salvar nova senha',
                        isLoading: state.isSubmitting,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
