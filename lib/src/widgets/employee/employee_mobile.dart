import 'package:flutter/material.dart';

import '../page_widgets.dart';

/// Opt-in presentation for employee phones; admin and desktop stay unchanged.
class EmployeeMobileScope extends InheritedWidget {
  const EmployeeMobileScope({
    super.key,
    required this.navigate,
    required super.child,
  });

  final ValueChanged<int> navigate;

  static EmployeeMobileScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EmployeeMobileScope>();

  @override
  bool updateShouldNotify(EmployeeMobileScope oldWidget) =>
      navigate != oldWidget.navigate;
}

class EmployeeMobileChrome extends StatelessWidget {
  const EmployeeMobileChrome({
    super.key,
    required this.navigate,
    required this.child,
  });

  final ValueChanged<int> navigate;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final scheme = base.colorScheme;
    return EmployeeMobileScope(
      navigate: navigate,
      child: Theme(
        data: base.copyWith(
          snackBarTheme: base.snackBarTheme.copyWith(
            contentTextStyle: base.textTheme.bodyMedium?.copyWith(
              color: scheme.onInverseSurface,
            ),
          ),
          cardTheme: base.cardTheme.copyWith(
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: .55),
              ),
            ),
            clipBehavior: Clip.antiAlias,
          ),
          navigationBarTheme: base.navigationBarTheme.copyWith(
            height: 70,
            elevation: 0,
            indicatorColor: scheme.primaryContainer,
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              return base.textTheme.labelSmall?.copyWith(
                fontSize: 11,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: states.contains(WidgetState.selected)
                    ? scheme.primary
                    : scheme.onSurfaceVariant,
              );
            }),
          ),
          expansionTileTheme: base.expansionTileTheme.copyWith(
            shape: const Border(),
            collapsedShape: const Border(),
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
          ),
        ),
        child: child,
      ),
    );
  }
}

class MobileIconBadge extends StatelessWidget {
  const MobileIconBadge({super.key, required this.icon, this.color});

  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: tint, size: 22),
    );
  }
}

/// One line of an account of money: what it is, a remark under it and the
/// amount at the right edge.
class MobileDetailRow extends StatelessWidget {
  const MobileDetailRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
    this.note,
    this.deducted = false,
    this.added = false,
  });

  final IconData icon;
  final String label;
  final String value;

  /// What the amount is for, in the words of whoever set it; read in full.
  final String? detail;

  /// A remark under the label: hours, a date, who set the amount.
  final String? note;

  /// Money that was taken off: the row is drawn in the colour of a loss.
  final bool deducted;

  /// Money that was added: the row is drawn in the colour of a gain.
  final bool added;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final gain = salaryAdditionColor(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: deducted
                    ? colors.errorContainer
                    : added
                    ? gain.withValues(alpha: .12)
                    : colors.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 18,
                color: deducted
                    ? Theme.of(context).brightness == Brightness.dark
                          ? colors.onErrorContainer
                          : colors.error
                    : added
                    ? gain
                    : colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: colors.onSurface,
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail!,
                      style: TextStyle(fontSize: 13, color: colors.onSurface),
                    ),
                  ],
                  if (note != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      note!,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Not flexible: the amount ends at the edge.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * .45),
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: deducted || added
                      ? FontWeight.w700
                      : FontWeight.w600,
                  color: deducted
                      ? colors.error
                      : added
                      ? gain
                      : colors.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
