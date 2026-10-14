import 'package:flutter/material.dart';

import 'bc_logo.dart';
import 'theme/theme.dart';
import 'admin/admin_mobile.dart';
import 'employee/employee_mobile.dart';
import 'equal_height_grid.dart';

/// Says [message] in the bar at the bottom of the screen.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class PageLayout extends StatelessWidget {
  const PageLayout({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.actions = const [],
    this.titleLeading,
    this.titleTrailing,
    this.overline,
    this.consistentStyle = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget> actions;
  final Widget? titleLeading;
  final Widget? titleTrailing;

  /// A short brand line over the title; the home page uses it.
  final String? overline;

  /// Common pages use the same layout regardless of their navigation shell.
  final bool consistentStyle;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 720;
    final employeeMobile = EmployeeMobileScope.maybeOf(context) != null;
    final adminMobile = AdminMobileScope.maybeOf(context) != null;
    final mobilePage =
        compact && (consistentStyle || employeeMobile || adminMobile);
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    // Mobile pages carry the BC mark next to their title.
    final leading =
        titleLeading ??
        (mobilePage
            ? Padding(
                padding: const EdgeInsets.only(right: 8),
                child: BcLogo(compact: true, size: overline == null ? 32 : 40),
              )
            : null);
    Widget heading(TextStyle? style) {
      final brand = overline;
      if (brand == null) return Text(title, style: style);
      final theme = Theme.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            brand,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: .4,
              color: theme.brightness == Brightness.dark
                  ? theme.colorScheme.primary
                  : BcPalette.brandPurple,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    }

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            compact ? 16 : 24,
            compact ? 16 : 28,
            compact ? 16 : 24,
            12,
          ),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (compact && (consistentStyle || adminMobile)) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              if (leading != null) ...[
                                leading,
                                const SizedBox(width: 4),
                              ],
                              Expanded(
                                child: heading(
                                  Theme.of(context).textTheme.headlineSmall,
                                ),
                              ),
                              if (titleTrailing != null) ...[
                                const SizedBox(width: 8),
                                titleTrailing!,
                              ],
                              if (actions.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                ...actions,
                              ],
                            ],
                          ),
                          if (hasSubtitle) ...[
                            const SizedBox(height: 4),
                            Text(
                              subtitle!,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ],
                      );
                    }
                    final headingBlock = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (leading != null) ...[
                              leading,
                              const SizedBox(width: 4),
                            ],
                            Expanded(
                              child: heading(
                                compact
                                    ? Theme.of(context).textTheme.headlineSmall
                                    : Theme.of(
                                        context,
                                      ).textTheme.headlineMedium,
                              ),
                            ),
                            if (titleTrailing != null) ...[
                              const SizedBox(width: 8),
                              titleTrailing!,
                            ],
                          ],
                        ),
                        if (hasSubtitle) ...[
                          const SizedBox(height: 6),
                          Text(
                            subtitle!,
                            style:
                                (employeeMobile || adminMobile
                                        ? Theme.of(context).textTheme.bodySmall
                                        : Theme.of(context).textTheme.bodyLarge)
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                          ),
                        ],
                      ],
                    );
                    final actionBar = Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: actions,
                    );
                    if (constraints.maxWidth < 700 &&
                        actions.isNotEmpty &&
                        !((employeeMobile || adminMobile) &&
                            actions.length == 1 &&
                            actions.first is IconButton)) {
                      return SizedBox(
                        width: adminMobile ? double.infinity : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            headingBlock,
                            const SizedBox(height: 18),
                            actionBar,
                          ],
                        ),
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: headingBlock),
                        if (actions.isNotEmpty) ...[
                          const SizedBox(width: 16),
                          actionBar,
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            mobilePage ? 16 : 24,
            mobilePage ? 8 : 16,
            mobilePage ? 16 : 24,
            mobilePage
                ? 24 + MediaQuery.paddingOf(context).bottom
                : compact
                ? 120
                : 40,
          ),
          sliver: SliverList.list(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: Column(children: children),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    this.crossAxisAlignment = CrossAxisAlignment.end,
    this.allowStacking = true,
  });

  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final CrossAxisAlignment crossAxisAlignment;
  final bool allowStacking;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Text(title!, style: Theme.of(context).textTheme.titleLarge),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (AdminMobileScope.maybeOf(context) != null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (title != null)
                      Expanded(
                        child: Text(
                          title!,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      )
                    else
                      const Spacer(),
                    if (trailing != null) ...[
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth * .52,
                        ),
                        child: trailing!,
                      ),
                    ],
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            );
          }
          if (trailing != null && allowStacking && constraints.maxWidth < 600) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heading, const SizedBox(height: 8), trailing!],
            );
          }
          return Row(
            crossAxisAlignment: crossAxisAlignment,
            children: [
              Expanded(child: heading),
              ?trailing,
            ],
          );
        },
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.note,
    this.iconColor,
    this.deduction,
    this.deductions = const [],
  });

  final IconData icon;
  final String label;
  final String value;
  final String? note;
  final Color? iconColor;
  final String? deduction;
  final List<String> deductions;

  /// What is taken off the value: one amount under another, beside it.
  Widget? _taken(TextStyle? style) {
    final lines = [?deduction, ...deductions];
    if (lines.isEmpty) return null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final item in lines) Text('−$item', style: style)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = iconColor ?? scheme.primary;
    if (EmployeeMobileScope.maybeOf(context) != null ||
        AdminMobileScope.maybeOf(context) != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: scheme.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  Text(
                    value,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  ?_taken(
                    Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.error,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (note != null) ...[
                const SizedBox(height: 8),
                Text(
                  note!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 20),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 10,
              runSpacing: 2,
              children: [
                Text(value, style: Theme.of(context).textTheme.headlineSmall),
                ?_taken(
                  Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: scheme.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (note != null) ...[
              const SizedBox(height: 10),
              Text(
                note!,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: scheme.primary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .11),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 230,
    this.spacing = 16,
    this.equalHeights = true,
  });

  final List<Widget> children;
  final double minItemWidth;
  final double spacing;

  /// Expandable cards retain their natural animated height.
  final bool equalHeights;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (children.isEmpty) return const SizedBox.shrink();
      final desktop = MediaQuery.sizeOf(context).width >= 720;
      final count =
          (desktop
                  ? (constraints.maxWidth + spacing) / (minItemWidth + spacing)
                  : constraints.maxWidth / minItemWidth)
              .floor()
              .clamp(1, children.length);
      if (desktop && equalHeights) {
        return EqualHeightGrid(
          columns: count,
          spacing: spacing,
          children: children,
        );
      }
      final width = (constraints.maxWidth - spacing * (count - 1)) / count;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: children
            .map((child) => SizedBox(width: width, child: child))
            .toList(growable: false),
      );
    },
  );
}
