import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';
import 'app_dialog.dart';

/// Shared search-adjacent filter affordance for Employees and Team.
class FiltersButton extends StatelessWidget {
  const FiltersButton({
    super.key,
    required this.id,
    required this.activeCount,
    required this.onPressed,
  });
  final String id;
  final int activeCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton.outlined(
      key: ValueKey('$id-filters-toggle'),
      tooltip: S.of(context).filtersLabel,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: BorderSide(
          color: activeCount > 0 ? colors.primary : colors.outlineVariant,
        ),
        backgroundColor: activeCount > 0 ? colors.primaryContainer : null,
      ),
      icon: Badge.count(
        key: ValueKey('$id-filters-count'),
        backgroundColor: colors.primary,
        textColor: colors.onPrimary,
        count: activeCount,
        isLabelVisible: activeCount > 0,
        child: const Icon(Icons.tune_rounded, size: 20),
      ),
    );
  }
}

class FiltersDialog extends StatelessWidget {
  const FiltersDialog({
    super.key,
    required this.id,
    required this.child,
    required this.onReset,
    required this.onApply,
  });
  final String id;
  final Widget child;
  final VoidCallback onReset;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final actions = [
      TextButton(
        key: ValueKey('$id-filters-reset'),
        onPressed: onReset,
        child: Text(S.of(context).filtersReset),
      ),
      FilledButton(
        key: ValueKey('$id-filters-apply'),
        onPressed: onApply,
        child: Text(S.of(context).filtersApply),
      ),
    ];
    final stackActions =
        MediaQuery.sizeOf(context).width < 380 &&
        MediaQuery.textScalerOf(context).scale(14) > 18;
    return AppDialog(
      key: ValueKey('$id-filters-dialog'),
      icon: Icons.tune_rounded,
      title: Row(
        children: [
          Expanded(child: Text(S.of(context).filtersLabel)),
          IconButton(
            key: ValueKey('$id-filters-close'),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ],
      ),
      content: SizedBox(width: 400, child: child),
      actions: stackActions
          ? [
              SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    actions.last,
                    const SizedBox(height: 6),
                    actions.first,
                  ],
                ),
              ),
            ]
          : actions,
    );
  }
}

/// Full-width, keyboard-accessible option shared by both filter lists.
class FilterChoiceTile extends StatelessWidget {
  const FilterChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final Widget label;
  final Widget? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        checked: selected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: selected ? colors.primaryContainer : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      IconTheme(
                        data: IconThemeData(size: 20, color: colors.primary),
                        child: icon!,
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: DefaultTextStyle.merge(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected
                              ? colors.onPrimaryContainer
                              : colors.onSurface,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                        child: label,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: selected ? colors.primary : colors.outline,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
