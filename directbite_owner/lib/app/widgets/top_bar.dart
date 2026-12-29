import 'package:flutter/material.dart';

import 'icon_action_button.dart';

/// The page title with its buttons, the same height on every page.
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.onBack,
    this.leading,
    this.actions = const [],
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            if (onBack != null) ...[
              IconActionButton(
                icon: Icons.arrow_back_rounded,
                onTap: onBack!,
                tooltip: 'Back',
              ),
              const SizedBox(width: 12),
            ],
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
            ),
            for (final action in actions) ...[const SizedBox(width: 8), action],
          ],
        ),
      ),
    );
  }
}

/// The small orange button in a top bar: "Add dish", "New deal".
class TopBarButton extends StatelessWidget {
  const TopBarButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onTap,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: Text(label),
    );
  }
}
