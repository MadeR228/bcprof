import 'package:flutter/material.dart';

import '../../localization/app_localizations.dart';
import '../../models/models.dart';

/// The options panel of an employee search field: a result count, then one
/// row per person with an initials avatar, the name with the typed text
/// emphasised, a details line and a check mark on the current choice.
class WorkerSearchOptions extends StatelessWidget {
  const WorkerSearchOptions({
    super.key,
    required this.users,
    required this.query,
    required this.onSelected,
    required this.detailsOf,
    required this.optionKeyPrefix,
    required this.maxWidth,
    this.selectedUserId,
    this.maxHeight = 320,
    this.enabled = true,
    this.total,
  });

  final List<AppUser> users;

  /// How many people the search matches when [users] is only the first of
  /// them; the count line then tells that typing more narrows the list.
  final int? total;

  /// The text typed in the field; its first occurrence in a name is marked.
  final String query;
  final ValueChanged<AppUser> onSelected;
  final String Function(AppUser user) detailsOf;

  /// Rows are keyed `<prefix>-<user id>`.
  final String optionKeyPrefix;
  final double maxWidth;
  final String? selectedUserId;
  final double maxHeight;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final highlighted = AutocompleteHighlightedOption.of(context);
    // The Autocomplete places and aligns this panel next to its field (above
    // or below, see `optionsViewOpenDirection`) and limits it to the free
    // space there, so the panel only sizes itself to its content.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        key: ValueKey('$optionKeyPrefix-panel'),
        color: colors.surface,
        elevation: 10,
        shadowColor: colors.shadow.withValues(alpha: .35),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Text(
                  S
                      .of(context)
                      .adminResultsCount(
                        total != null && total! > users.length
                            ? total!
                            : users.length,
                      ),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                  shrinkWrap: true,
                  itemCount: users.length,
                  itemBuilder: (context, index) => _WorkerOption(
                    key: ValueKey('$optionKeyPrefix-${users[index].id}'),
                    user: users[index],
                    query: query,
                    details: detailsOf(users[index]),
                    selected: users[index].id == selectedUserId,
                    highlighted: highlighted == index,
                    onTap: enabled ? () => onSelected(users[index]) : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkerOption extends StatelessWidget {
  const _WorkerOption({
    super.key,
    required this.user,
    required this.query,
    required this.details,
    required this.selected,
    required this.highlighted,
    required this.onTap,
  });

  final AppUser user;
  final String query;
  final String details;
  final bool selected;
  final bool highlighted;
  final VoidCallback? onTap;

  /// The name with the first match of the first typed word emphasised.
  TextSpan _name(TextStyle? base, Color accent) {
    final name = user.displayName;
    final term = query.trim().split(RegExp(r'\s+')).first.toLowerCase();
    final start = term.isEmpty ? -1 : name.toLowerCase().indexOf(term);
    if (start < 0) return TextSpan(text: name, style: base);
    final end = start + term.length;
    return TextSpan(
      style: base,
      children: [
        TextSpan(text: name.substring(0, start)),
        TextSpan(
          text: name.substring(start, end),
          style: TextStyle(color: accent, fontWeight: FontWeight.w700),
        ),
        TextSpan(text: name.substring(end)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: selected
          ? colors.primaryContainer
          : highlighted
          ? colors.surfaceContainer
          : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: selected
                      ? colors.primary
                      : colors.primary.withValues(alpha: .12),
                  foregroundColor: selected ? colors.onPrimary : colors.primary,
                  child: Text(
                    user.initials,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected ? colors.onPrimary : colors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text.rich(
                        _name(
                          theme.textTheme.titleSmall?.copyWith(
                            color: selected
                                ? colors.onPrimaryContainer
                                : colors.onSurface,
                          ),
                          colors.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          details,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: selected
                                ? colors.onPrimaryContainer
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.check_rounded, size: 20, color: colors.primary),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
