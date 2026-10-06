import 'package:flutter/material.dart';

import '../theme/surface_theme.dart';

/// Presentation-only opt-in for compact admin layouts; no account data changes.
class AdminMobileScope extends InheritedWidget {
  const AdminMobileScope({
    super.key,
    required this.navigate,
    required super.child,
  });
  final ValueChanged<int> navigate;
  static AdminMobileScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AdminMobileScope>();
  @override
  bool updateShouldNotify(AdminMobileScope oldWidget) =>
      navigate != oldWidget.navigate;
}

class AdminMobileChrome extends StatelessWidget {
  const AdminMobileChrome({
    super.key,
    required this.navigate,
    required this.child,
  });
  final ValueChanged<int> navigate;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AdminMobileScope(
      navigate: navigate,
      child: Theme(data: adminPanelTheme(Theme.of(context)), child: child),
    );
  }
}

ThemeData adminPanelTheme(ThemeData base) => compactSurfaceTheme(base);

/// One destination of the administrator "More" menu.
class AdminMoreEntry {
  const AdminMoreEntry({
    required this.index,
    required this.icon,
    required this.label,
    required this.hint,
  });

  /// Destination index passed back when the entry is chosen.
  final int index;
  final IconData icon;
  final String label;
  final String hint;
}

/// Content of the administrator "More" sheet: requests lead the list (as a
/// brand card with the count only while some await a decision), sections
/// follow as a two-column tile grid, and settings close it as a quiet row.
class AdminMoreMenu extends StatelessWidget {
  const AdminMoreMenu({
    super.key,
    required this.requests,
    required this.pendingRequests,
    required this.sections,
    required this.selectedIndex,
    required this.onSelected,
  });

  final AdminMoreEntry requests;
  final int pendingRequests;
  final List<AdminMoreEntry> sections;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _radius = BorderRadius.all(Radius.circular(20));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
      height: 1.35,
    );

    Widget badge(IconData icon, Color background, Color foreground) =>
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, size: 20, color: foreground),
        );

    Widget surface(AdminMoreEntry entry, Widget child) {
      final selected = entry.index == selectedIndex;
      return Material(
        key: ValueKey('admin-more-destination-${entry.index}'),
        color: selected ? colors.primaryContainer : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: _radius,
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: () => onSelected(entry.index), child: child),
      );
    }

    Widget tile(AdminMoreEntry entry) => surface(
      entry,
      Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            badge(
              entry.icon,
              colors.primary.withValues(alpha: .12),
              colors.primary,
            ),
            const SizedBox(height: 14),
            // A long name shrinks to one line instead of breaking mid-word.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                entry.label,
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.titleSmall,
              ),
            ),
            const SizedBox(height: 3),
            Text(entry.hint, style: muted),
          ],
        ),
      ),
    );

    // Requests call for attention only while something awaits a decision.
    final urgent = pendingRequests > 0;
    final requestsSelected = requests.index == selectedIndex;
    final requestsForeground = urgent ? colors.onPrimary : colors.onSurface;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          key: ValueKey('admin-more-destination-${requests.index}'),
          color: urgent
              ? colors.primary
              : requestsSelected
              ? colors.primaryContainer
              : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: _radius,
            side: urgent
                ? BorderSide.none
                : BorderSide(
                    color: requestsSelected
                        ? colors.primary
                        : colors.outlineVariant,
                  ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSelected(requests.index),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: urgent
                          ? colors.onPrimary.withValues(alpha: .16)
                          : colors.primary.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      requests.icon,
                      size: 22,
                      color: urgent ? colors.onPrimary : colors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          requests.label,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: requestsForeground,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          requests.hint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: urgent
                                ? colors.onPrimary.withValues(alpha: .86)
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (urgent) ...[
                    const SizedBox(width: 12),
                    Container(
                      key: const ValueKey('admin-more-requests-count'),
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.onPrimary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '$pendingRequests',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: urgent ? colors.onPrimary : colors.outline,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < sections.length; i += 2) ...[
          // Tiles of one row share the height of the taller one.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tile(sections[i])),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < sections.length
                      ? tile(sections[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class AdminQuickAction extends StatelessWidget {
  const AdminQuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: selected ? colors.primaryContainer : colors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: colors.primary, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
