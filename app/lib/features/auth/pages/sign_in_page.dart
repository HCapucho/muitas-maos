import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/validation/validators.dart';
import '../../../core/widgets/form_error.dart';
import '../../../core/widgets/submit_button.dart';
import '../cubit/auth_form_cubit.dart';
import '../data/auth_repository.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/check_email.dart';
import '../widgets/password_field.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({super.key, this.from});

  /// Page to return to after login (e.g. an invite link).
  final String? from;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthFormCubit(context.read<AuthRepository>()),
      child: _SignInView(from: from),
    );
  }
}

class _SignInView extends StatefulWidget {
  const _SignInView({this.from});

  final String? from;

  @override
  State<_SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<_SignInView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthFormCubit>().signIn(
      email: _email.text,
      password: _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final from = widget.from;
    return AuthScaffold(
      animatedBrand: true,
      title: 'Entrar',
      subtitle: from != null && from.startsWith('/convite/')
          ? 'Entre ou crie sua conta para aceitar o convite.'
          : null,
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                label: 'Senha',
                validator: Validators.required('Informe a senha.'),
                onSubmitted: (_) => _submit(),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.go('/esqueci-a-senha'),
                  child: const Text('Esqueci a senha'),
                ),
              ),
              const SizedBox(height: 8),
              BlocBuilder<AuthFormCubit, AuthFormState>(
                builder: (context, state) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.errorMessage != null) ...[
                      FormError(state.errorMessage!),
                      if (state.needsEmailConfirmation)
                        ResendConfirmation(email: _email.text, from: from),
                      const SizedBox(height: 16),
                    ],
                    SubmitButton(
                      label: 'Entrar',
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
                  const Text('Ainda não tem conta?'),
                  TextButton(
                    onPressed: () => context.go(
                      Uri(
                        path: '/criar-conta',
                        queryParameters: from == null ? null : {'de': from},
                      ).toString(),
                    ),
                    child: const Text('Criar conta'),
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
