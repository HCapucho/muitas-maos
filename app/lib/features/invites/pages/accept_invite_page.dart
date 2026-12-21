import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/state/submit_status.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/empty_state.dart';
import '../cubit/accept_invite_cubit.dart';
import '../data/invites_repository.dart';

/// Opened from an invite link. The router only lets logged users in here.
class AcceptInvitePage extends StatelessWidget {
  const AcceptInvitePage({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          AcceptInviteCubit(context.read<InvitesRepository>())..accept(code),
      child: BlocConsumer<AcceptInviteCubit, AcceptInviteState>(
        listenWhen: (previous, current) =>
            current.status == SubmitStatus.success,
        listener: (context, state) async {
          // Lets the logo animation finish before moving on.
          await Future<void>.delayed(const Duration(milliseconds: 1600));
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Convite aceito. Agora vocês cuidam juntos.'),
            ),
          );
          context.go('/pessoas/${state.careRecipientId}');
        },
        builder: (context, state) {
          final theme = Theme.of(context);
          if (state.status == SubmitStatus.failure) {
            return Scaffold(
              body: EmptyState(
                title: 'Convite não encontrado',
                message:
                    state.errorMessage ??
                    'Peça um link novo para quem convidou você.',
                action: 'Ir para o início',
                onAction: () => context.go('/'),
              ),
            );
          }
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: Scaffold(
              backgroundColor: AppColors.teal,
              body: Stack(
                children: [
                  const Positioned(
                    top: -30,
                    right: -70,
                    child: BrandWatermark(height: 300, opacity: 0.06),
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const BrandBadge(size: 120, animated: true),
                          const SizedBox(height: 28),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: Text(
                              state.status == SubmitStatus.success
                                  ? 'Agora vocês cuidam juntos'
                                  : 'Aceitando o convite',
                              key: ValueKey(state.status),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: AppColors.cream,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
