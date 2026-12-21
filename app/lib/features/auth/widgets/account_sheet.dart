import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/person_figure.dart';
import '../cubit/auth_cubit.dart';

/// Round avatar of the logged user, for the teal header. Opens the account.
class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthCubit cubit) => cubit.state.user);
    return Tooltip(
      message: 'Sua conta',
      child: Material(
        color: AppColors.cream,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _showAccountSheet(context),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: PersonFigure(seed: user?.id ?? '', size: 38, circle: true),
          ),
        ),
      ),
    );
  }
}

Future<void> _showAccountSheet(BuildContext context) {
  final auth = context.read<AuthCubit>();
  final user = auth.state.user;
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PersonFigure(seed: user?.id ?? '', size: 76, circle: true),
              const SizedBox(height: 14),
              Text(user?.name ?? '', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 2),
              Text(
                user?.email ?? '',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: 28),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  auth.signOut();
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sair da conta'),
              ),
            ],
          ),
        ),
      );
    },
  );
}
