import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../state/submit_cubit.dart';
import 'form_error.dart';
import 'submit_button.dart';

/// Opens a bottom sheet with its own [SubmitCubit].
Future<T?> showAppSheet<T>(BuildContext context, Widget sheet) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => BlocProvider(create: (_) => SubmitCubit(), child: sheet),
  );
}

/// Layout of a sheet with a form: title, content, error and main button.
class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    required this.submitLabel,
    required this.onSubmit,
    this.submitColor,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final String submitLabel;

  /// Runs inside [SubmitCubit.run]; the sheet closes when it works.
  final Future<void> Function() onSubmit;
  final Color? submitColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = this.subtitle;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.headlineSmall),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.inkSoft,
                ),
              ),
            ],
            const SizedBox(height: 22),
            ...children,
            const SizedBox(height: 24),
            BlocBuilder<SubmitCubit, SubmitState>(
              builder: (context, state) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.errorMessage != null) ...[
                    FormError(state.errorMessage!),
                    const SizedBox(height: 14),
                  ],
                  Theme(
                    data: submitColor == null
                        ? theme
                        : theme.copyWith(
                            colorScheme: theme.colorScheme.copyWith(
                              primary: submitColor,
                            ),
                          ),
                    child: SubmitButton(
                      label: submitLabel,
                      isLoading: state.isSubmitting,
                      onPressed: () async {
                        final ok = await context.read<SubmitCubit>().run(
                          onSubmit,
                        );
                        if (ok && context.mounted) {
                          Navigator.of(context).pop(true);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks before something that can't be undone. True when confirmed.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Voltar'),
        ),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: destructive ? AppColors.danger : AppColors.teal,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return answer ?? false;
}

/// Short message at the bottom of the screen.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
