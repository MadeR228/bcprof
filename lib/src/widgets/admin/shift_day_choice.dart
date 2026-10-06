import 'package:flutter/material.dart';

/// One option of the "what to assign on this day" list: an optional icon, a
/// title with an optional tag, an optional details line and a radio mark.
class ShiftDayChoice extends StatelessWidget {
  const ShiftDayChoice({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.icon,
    this.subtitle,
    this.tag,
    this.extra = false,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final bool selected;

  /// Null when the option cannot be chosen; [subtitle] then says why.
  final VoidCallback? onTap;

  /// The workplace the shift belongs to.
  final String? tag;

  /// An extra shift stands apart from the regular shift types.
  final bool extra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final enabled = onTap != null;
    final accent = extra
        ? (dark ? const Color(0xFFF0D9A8) : const Color(0xFF7A5210))
        : colors.primary;
    final outline = extra ? const Color(0xFFB98A3E) : colors.outlineVariant;
    final idleFill = extra
        ? (dark ? const Color(0xFF33270F) : const Color(0xFFFBF3E4))
        : colors.surface;
    final iconFill = extra
        ? (dark ? const Color(0xFF4A3712) : const Color(0xFFF3DFB8))
        : colors.primary.withValues(alpha: .12);
    final details = extra ? accent : colors.onSurfaceVariant;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : .55,
        child: Material(
          color: selected
              ? accent.withValues(alpha: dark ? .22 : .12)
              : idleFill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected ? accent : outline,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: selected ? accent : iconFill,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          icon,
                          size: 20,
                          color: selected
                              ? (extra
                                    ? (dark
                                          ? const Color(0xFF33270F)
                                          : Colors.white)
                                    : colors.onPrimary)
                              : accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontSize: 15,
                                    color: extra ? accent : null,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (tag case final tag?) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? colors.surface
                                        : colors.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    tag,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (subtitle case final subtitle?) ...[
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 12.5,
                                color: details,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 22,
                      color: selected ? accent : colors.outline,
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
