import 'package:material_ui/material_ui.dart';

/// Placeholder until login and the first screens exist.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Muitas Mãos',
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Cuidar fica leve quando é de muitas mãos.',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 24),
                Text(
                  'Remédios, receitas, consultas e exames de quem você ama, '
                  'organizados e divididos entre a família.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 32),
                Chip(
                  avatar: Icon(Icons.construction, color: colors.primary),
                  label: const Text('Em construção'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
