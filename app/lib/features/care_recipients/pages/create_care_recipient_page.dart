import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/state/submit_status.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/form_error.dart';
import '../../../core/widgets/page_bar.dart';
import '../../../core/widgets/submit_button.dart';
import '../cubit/create_care_recipient_cubit.dart';
import '../data/care_recipients_repository.dart';

class CreateCareRecipientPage extends StatelessWidget {
  const CreateCareRecipientPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          CreateCareRecipientCubit(context.read<CareRecipientsRepository>()),
      child: const _CreateCareRecipientView(),
    );
  }
}

class _CreateCareRecipientView extends StatefulWidget {
  const _CreateCareRecipientView();

  @override
  State<_CreateCareRecipientView> createState() =>
      _CreateCareRecipientViewState();
}

class _CreateCareRecipientViewState extends State<_CreateCareRecipientView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<CreateCareRecipientCubit>().create(
      name: _name.text,
      notes: _notes.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocListener<CreateCareRecipientCubit, CreateCareRecipientState>(
      listenWhen: (previous, current) => current.status == SubmitStatus.success,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Cadastro salvo.')));
        context.go('/pessoas/${state.createdId}');
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              PageBar(
                children: [PageBackButton(onPressed: () => context.go('/'))],
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Quem você vai cuidar?',
                              style: theme.textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Depois você cadastra os medicamentos e convida quem '
                              'cuida junto.',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 28),
                            TextFormField(
                              controller: _name,
                              textCapitalization: TextCapitalization.words,
                              validator: Validators.required('Informe o nome.'),
                              decoration: const InputDecoration(
                                labelText: 'Nome',
                                hintText: 'Ex.: Dona Maria',
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _notes,
                              minLines: 3,
                              maxLines: 6,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: const InputDecoration(
                                labelText: 'Observações (opcional)',
                                hintText: 'Alergias, cuidados importantes...',
                                alignLabelWithHint: true,
                              ),
                            ),
                            const SizedBox(height: 28),
                            BlocBuilder<
                              CreateCareRecipientCubit,
                              CreateCareRecipientState
                            >(
                              builder: (context, state) => Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (state.errorMessage != null) ...[
                                    FormError(state.errorMessage!),
                                    const SizedBox(height: 16),
                                  ],
                                  SubmitButton(
                                    label: 'Cadastrar',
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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
