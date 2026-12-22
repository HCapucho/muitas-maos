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
import '../widgets/check_email.dart';
import '../widgets/password_field.dart';

class SignUpPage extends StatelessWidget {
  const SignUpPage({super.key, this.from});

  final String? from;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthFormCubit(context.read<AuthRepository>()),
      child: _SignUpView(from: from),
    );
  }
}

class _SignUpView extends StatefulWidget {
  const _SignUpView({this.from});

  final String? from;

  @override
  State<_SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<_SignUpView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthFormCubit>().signUp(
      name: _name.text,
      email: _email.text,
      password: _password.text,
      from: widget.from,
    );
  }

  @override
  Widget build(BuildContext context) {
    final from = widget.from;
    if (context.select(
      (AuthFormCubit cubit) =>
          cubit.state.status == SubmitStatus.success &&
          cubit.state.needsEmailConfirmation,
    )) {
      return CheckEmail(email: _email.text.trim(), from: from);
    }
    return AuthScaffold(
      title: 'Criar conta',
      subtitle: 'Seu nome aparece para quem cuida junto com você.',
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                validator: Validators.required('Informe seu nome.'),
                decoration: const InputDecoration(labelText: 'Seu nome'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: Validators.email,
                decoration: const InputDecoration(labelText: 'E-mail'),
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _password,
                label: 'Senha (mínimo de 8 caracteres)',
                isNewPassword: true,
                validator: Validators.newPassword,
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
                      label: 'Criar conta',
                      isLoading: state.isSubmitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Já tem conta?'),
                  TextButton(
                    onPressed: () => context.go(
                      Uri(
                        path: '/entrar',
                        queryParameters: from == null ? null : {'de': from},
                      ).toString(),
                    ),
                    child: const Text('Entrar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
