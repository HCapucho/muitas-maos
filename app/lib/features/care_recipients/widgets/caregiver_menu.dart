import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../appointments/cubit/appointments_cubit.dart';
import '../cubit/care_recipient_cubit.dart';
import '../data/care_recipient.dart';
import '../data/care_recipients_repository.dart';

enum _Action { toggleAdmin, remove, leave }

/// What can be done with a caregiver: the admin changes the role or removes;
/// everyone can leave.
class CaregiverMenu extends StatelessWidget {
  const CaregiverMenu({
    super.key,
    required this.careRecipient,
    required this.caregiver,
    required this.isMe,
  });

  final CareRecipient careRecipient;
  final Caregiver caregiver;
  final bool isMe;

  Future<void> _run(BuildContext context, _Action action) async {
    final repository = context.read<CareRecipientsRepository>();
    final cubit = context.read<CareRecipientCubit>();
    final appointments = context.read<AppointmentsCubit>();

    if (action != _Action.toggleAdmin) {
      final confirmed = await confirmAction(
        context,
        title: isMe
            ? 'Parar de cuidar de ${careRecipient.name}?'
            : 'Remover ${caregiver.name}?',
        message: isMe
            ? 'Você deixa de ver tudo sobre ${careRecipient.name}. Para '
                  'voltar, vai precisar de um novo convite.'
            : '${caregiver.name} deixa de ver tudo sobre '
                  '${careRecipient.name}. O que já fez continua no histórico, sem o nome.',
        confirmLabel: isMe ? 'Parar de cuidar' : 'Remover',
        destructive: true,
      );
      if (!confirmed) return;
    }

    try {
      if (action == _Action.toggleAdmin) {
        await repository.setAdmin(
          careRecipient.id,
          caregiver.userId,
          isAdmin: !caregiver.isAdmin,
        );
      } else {
        await repository.removeCaregiver(careRecipient.id, caregiver.userId);
      }
      if (action == _Action.leave) {
        if (!context.mounted) return;
        showMessage(context, 'Você parou de cuidar de ${careRecipient.name}.');
        context.go('/');
        return;
      }
      await Future.wait([
        cubit.load(quiet: true),
        appointments.load(quiet: true),
      ]);
    } on AppException catch (error) {
      if (context.mounted) showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_Action>(
      tooltip: 'Opções de ${caregiver.name}',
      icon: const Icon(Icons.more_vert_rounded, color: AppColors.inkSoft),
      onSelected: (action) => _run(context, action),
      itemBuilder: (_) => [
        if (careRecipient.isAdmin)
          PopupMenuItem(
            value: _Action.toggleAdmin,
            child: Text(
              caregiver.isAdmin
                  ? 'Tirar da administração'
                  : 'Passar a administrar também',
            ),
          ),
        PopupMenuItem(
          value: isMe ? _Action.leave : _Action.remove,
          child: Text(
            isMe ? 'Parar de cuidar' : 'Remover',
            style: const TextStyle(color: AppColors.danger),
          ),
        ),
      ],
    );
  }
}
