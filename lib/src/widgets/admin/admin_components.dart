import 'package:flutter/material.dart';

import '../app_dialog.dart';

class AdminHeaderAction extends StatelessWidget {
  const AdminHeaderAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => MediaQuery.sizeOf(context).width < 720
      ? IconButton.filledTonal(
          tooltip: label,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            minimumSize: const Size.square(34),
            maximumSize: const Size.square(34),
            padding: const EdgeInsets.all(7),
            tapTargetSize: MaterialTapTargetSize.padded,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: Icon(icon, size: 18),
        )
      : FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label),
        );
}

/// Shared admin list layout: actions never squeeze the record's name on phones.
class AdminRecordTile extends StatelessWidget {
  const AdminRecordTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.contentPadding = const EdgeInsets.all(12),
    this.stackTrailingOnCompact = true,
    this.trailingOnTop = false,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry contentPadding;

  /// Moves wide trailing content below the details on narrow screens. Compact
  /// actions such as a few icon buttons can stay beside the title instead.
  final bool stackTrailingOnCompact;

  /// Puts the trailing content beside the title, not in the middle of
  /// details that run over several lines.
  final bool trailingOnTop;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: contentPadding,
      child: Builder(
        builder: (context) {
          final stacked =
              stackTrailingOnCompact &&
              MediaQuery.sizeOf(context).width < 720 &&
              trailing is! IconButton &&
              trailing is! Icon &&
              trailing is! Tooltip;
          final details = Row(
            crossAxisAlignment: trailingOnTop
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DefaultTextStyle.merge(
                      style: Theme.of(context).textTheme.titleSmall,
                      child: title,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      DefaultTextStyle.merge(
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                        child: subtitle!,
                      ),
                    ],
                  ],
                ),
              ),
              if (!stacked && trailing != null) ...[
                const SizedBox(width: 16),
                trailing!,
              ],
            ],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              details,
              if (stacked && trailing != null) ...[
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: trailing!),
              ],
            ],
          );
        },
      ),
    ),
  );
}

/// The sections of a page under one line: the one on screen is underlined.
/// A section may say how much it holds, and what the section on screen lets
/// one add may stand beside them.
class AdminUnderlineTabs extends StatelessWidget {
  const AdminUnderlineTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    required this.keyPrefix,
    this.counts = const [],
    this.action,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final String keyPrefix;

  /// How much each section holds, where it is worth saying: a section
  /// without a count, or with none of it, shows no number.
  final List<int?> counts;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (index, label) in labels.indexed)
                    Semantics(
                      selected: selected == index,
                      button: true,
                      child: InkWell(
                        key: ValueKey('$keyPrefix-$index'),
                        onTap: () => onSelected(index),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                width: 3,
                                color: selected == index
                                    ? colors.primary
                                    : Colors.transparent,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                label,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: selected == index
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: selected == index
                                      ? colors.onSurface
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                              if ((index < counts.length ? counts[index] : null)
                                  case final count? when count > 0) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected == index
                                        ? colors.primaryContainer
                                        : colors.surfaceContainerHigh,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '$count',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: selected == index
                                          ? colors.onPrimaryContainer
                                          : colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (action case final action?) ...[
            const SizedBox(width: 12),
            Padding(padding: const EdgeInsets.only(bottom: 6), child: action),
          ],
        ],
      ),
    );
  }
}

class AdminEmptyState extends StatelessWidget {
  const AdminEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });
  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: AdminIconBadge(icon: icon, size: 52)),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    ),
  );
}

class AdminIconBadge extends StatelessWidget {
  const AdminIconBadge({super.key, required this.icon, this.size = 42});
  final IconData icon;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(icon, color: Theme.of(context).colorScheme.primary, size: 22),
  );
}

/// Form controls get full width on phones and two equal columns on wide dialogs.
class AdminFormGrid extends StatelessWidget {
  const AdminFormGrid({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    // Avoid LayoutBuilder inside AlertDialog's intrinsic sizing pass.
    final columns = MediaQuery.sizeOf(context).width < 720 ? 1 : 2;
    if (columns == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            children[i],
          ],
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: children[i]),
        ],
      ],
    );
  }
}

/// AlertDialog keeps actions reachable while its content scrolls above the keyboard.
class AdminDialog extends StatelessWidget {
  const AdminDialog({
    super.key,
    required this.title,
    this.content,
    this.actions = const [],
    this.scrollable = true,
  });
  final Widget title;
  final Widget? content;
  final List<Widget> actions;
  final bool scrollable;
  @override
  Widget build(BuildContext context) => AppDialog(
    title: title,
    content: content,
    actions: actions,
    scrollable: scrollable,
  );
}
