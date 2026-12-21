import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/state/submit_status.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/form_error.dart';
import '../../../core/widgets/skeleton.dart';
import '../../care_recipients/data/care_recipient.dart';
import '../cubit/invite_cubit.dart';
import '../data/invites_repository.dart';

Future<void> showInviteSheet(
  BuildContext context,
  CareRecipient careRecipient,
) {
  final repository = context.read<InvitesRepository>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider(
      create: (_) => InviteCubit(repository)..create(careRecipient.id),
      child: _InviteSheet(careRecipient: careRecipient),
    ),
  );
}

class _InviteSheet extends StatefulWidget {
  const _InviteSheet({required this.careRecipient});

  final CareRecipient careRecipient;

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  bool _copied = false;

  Future<void> _copy(String link) async {
    try {
      await Clipboard.setData(ClipboardData(text: link));
      if (mounted) setState(() => _copied = true);
    } catch (_) {
      // Some browsers block the clipboard: the link stays selectable.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível copiar. Toque no link e copie.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: BlocBuilder<InviteCubit, InviteState>(
          builder: (context, state) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: BrandHands(width: 128)),
                const SizedBox(height: 18),
                Text(
                  'Convite para cuidar junto',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Quem abrir este link passa a cuidar de '
                  '${widget.careRecipient.name} com você. Ele vale por 7 dias '
                  'e serve para uma pessoa.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                switch (state.status) {
                  SubmitStatus.idle ||
                  SubmitStatus.submitting => const SkeletonBox(height: 56),
                  SubmitStatus.failure => FormError(
                    state.errorMessage ?? 'Não foi possível criar o convite.',
                  ),
                  SubmitStatus.success => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      boxShadow: AppShadows.card,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.link_rounded, color: AppColors.orange),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SelectableText(
                            state.link!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.teal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                },
                const SizedBox(height: 20),
                if (state.status == SubmitStatus.success)
                  FilledButton.icon(
                    onPressed: () => _copy(state.link!),
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: Icon(
                        _copied ? Icons.check_rounded : Icons.copy_rounded,
                        key: ValueKey(_copied),
                      ),
                    ),
                    label: Text(_copied ? 'Link copiado' : 'Copiar link'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
