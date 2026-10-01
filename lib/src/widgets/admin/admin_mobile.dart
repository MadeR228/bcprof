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
