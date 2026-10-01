import 'package:flutter/material.dart';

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

class MobileDetailRow extends StatelessWidget {
  const MobileDetailRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 3),
              Text(value, style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
        ),
      ],
    ),
  );
}
