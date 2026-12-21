import 'package:material_ui/material_ui.dart';

/// Max width of the main content on large screens.
const contentMaxWidth = 640.0;

/// Top bar aligned with the page content (not stretched to the window edges).
class PageBar extends StatelessWidget {
  const PageBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: contentMaxWidth + 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: SizedBox(height: 56, child: Row(children: children)),
        ),
      ),
    );
  }
}

/// Back arrow used in [PageBar].
class PageBackButton extends StatelessWidget {
  const PageBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Voltar',
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: onPressed,
    );
  }
}
