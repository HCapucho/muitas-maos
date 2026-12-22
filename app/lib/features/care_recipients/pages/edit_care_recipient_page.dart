import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/state/submit_cubit.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/form_error.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/submit_button.dart';
import '../cubit/care_recipient_cubit.dart';
import '../data/care_recipient.dart';
import '../data/care_recipients_repository.dart';
import 'care_recipient_scope.dart';

/// Changes the name and notes of the person. The admin can also delete them.
class EditCareRecipientPage extends StatelessWidget {
  const EditCareRecipientPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CareRecipientCubit>().state;
    final careRecipient = state.careRecipient;
    return HeaderPage(
      leading: HeaderBackButton(
        onPressed: () => context.go(context.personPath),
      ),
      title: 'Editar',
      heroHeight: 84,
      hero: SectionHero(title: 'Editar', context: careRecipient?.name),
      slivers: [
        if (careRecipient != null)
          SliverContent(
            top: 8,
            sliver: SliverToBoxAdapter(
              child: BlocProvider(
                create: (_) => SubmitCubit(),
                child: _Form(careRecipient: careRecipient),
              ),
            ),
          )
        else if (state.status == LoadStatus.failure)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: 'Não foi possível abrir',
              message: state.errorMessage ?? 'Verifique sua conexão.',
              action: 'Tentar de novo',
              onAction: () => context.read<CareRecipientCubit>().load(),
            ),
          )
        else
          const SliverContent(
            sliver: SliverToBoxAdapter(child: SkeletonBox(height: 220)),
          ),
      ],
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.careRecipient});

  final CareRecipient careRecipient;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.careRecipient.name);
  late final _notes = TextEditingController(text: widget.careRecipient.notes);

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final repository = context.read<CareRecipientsRepository>();
    final cubit = context.read<CareRecipientCubit>();
    final ok = await context.read<SubmitCubit>().run(() async {
      await repository.update(
        widget.careRecipient.id,
        name: _name.text,
        notes: _notes.text,
      );
      await cubit.load(quiet: true);
    });
    if (!ok || !mounted) return;
    showMessage(context, 'Alterações salvas.');
    context.go(context.personPath);
  }

  Future<void> _delete() async {
    final confirmed = await confirmAction(
      context,
      title: 'Apagar ${widget.careRecipient.name}?',
      message:
          'Medicamentos, receitas, fotos, consultas e todo o histórico são '
          'apagados para todos que cuidam. Não dá para desfazer.',
      confirmLabel: 'Apagar tudo',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final repository = context.read<CareRecipientsRepository>();
    final ok = await context.read<SubmitCubit>().run(
      () => repository.delete(widget.careRecipient.id),
    );
    if (!ok || !mounted) return;
    showMessage(context, 'Cadastro apagado.');
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            validator: Validators.required('Informe o nome.'),
            decoration: const InputDecoration(labelText: 'Nome'),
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
          BlocBuilder<SubmitCubit, SubmitState>(
            builder: (context, state) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.errorMessage != null) ...[
                  FormError(state.errorMessage!),
                  const SizedBox(height: 16),
                ],
                SubmitButton(
                  label: 'Salvar alterações',
                  isLoading: state.isSubmitting,
                  onPressed: _save,
                ),
                if (widget.careRecipient.isAdmin) ...[
                  const SizedBox(height: 16),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    onPressed: state.isSubmitting ? null : _delete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Apagar esta pessoa'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
