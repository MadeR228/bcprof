import 'package:flutter/material.dart';

import 'theme/surface_theme.dart';

/// Shared form surface: compact on phones, scrollable above fixed actions.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    this.icon,
    this.content,
    this.actions = const [],
    this.scrollable = true,
  });

  final Widget title;
  final IconData? icon;
  final Widget? content;
  final List<Widget> actions;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final theme = compactSurfaceTheme(Theme.of(context));
    final mobile = MediaQuery.sizeOf(context).width < 720;
    return Theme(
      data: theme,
      child: AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        actionsOverflowButtonSpacing: 8,
        titleTextStyle: theme.textTheme.titleLarge,
        title: icon == null
            ? title
            : Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: title),
                ],
              ),
        content: content,
        actions: mobile && actions.length == 2
            ? [
                SizedBox(
                  width: MediaQuery.sizeOf(context).width - 72,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: actions.first),
                        const SizedBox(width: 8),
                        Expanded(child: actions.last),
                      ],
                    ),
                  ),
                ),
              ]
            : actions,
        scrollable: scrollable,
      ),
    );
  }
}
