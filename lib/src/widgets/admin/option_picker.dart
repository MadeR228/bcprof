import 'package:flutter/material.dart';

import '../../localization/app_localizations.dart';
import '../theme/surface_theme.dart';

/// One row of an [OptionPicker].
class PickerOption {
  const PickerOption({
    required this.id,
    required this.title,
    this.details = '',
    this.icon,
  });

  final String id;
  final String title;

  /// A second line; it is searched together with [title].
  final String details;

  /// Shown in the avatar; without it the first letters of [title] are.
  final IconData? icon;
}

/// A field that opens a modal window with a searchable list, styled like the
/// employee search results: an avatar, a title, a details line and a check
/// mark on the current choice.
class OptionPicker extends StatelessWidget {
  const OptionPicker({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    required this.label,
    required this.icon,
    this.noneTitle,
    this.noneSubtitle = '',
    this.noneIcon = Icons.remove_circle_outline_rounded,
    this.helperText,
    this.errorText,
    this.searchHint,
    this.emptyText,
    this.keyPrefix = 'option-picker',
    this.enabled = true,
    this.showLabel = true,
  });

  final List<PickerOption> options;

  /// The chosen option id, or null for the "none" row.
  final String? value;
  final ValueChanged<String?> onChanged;
  final String label;

  /// The field icon while an option is chosen.
  final IconData icon;

  /// The row that clears the choice; without it one option must be chosen.
  final String? noneTitle;
  final String noneSubtitle;
  final IconData noneIcon;
  final String? helperText;
  final String? errorText;
  final String? searchHint;
  final String? emptyText;

  /// Parts are keyed `<prefix>-field`, `-panel` (the window), `-search`,
  /// `-empty`, `-option-none` and `-option-<id>`.
  final String keyPrefix;
  final bool enabled;

  /// Whether the field carries [label]; a form that writes its labels above
  /// the fields turns it off. The window of options is named by it either way.
  final bool showLabel;

  Future<void> _open(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    // A record, so that choosing the "none" row differs from closing.
    final chosen = await showDialog<({String? id})>(
      context: context,
      builder: (_) => _OptionPickerDialog(picker: this),
    );
    if (chosen != null) onChanged(chosen.id);
  }

  @override
  Widget build(BuildContext context) {
    final selected = options.where((option) => option.id == value).firstOrNull;
    return _HoverField(
      fieldKey: ValueKey('$keyPrefix-field'),
      onTap: enabled ? () => _open(context) : null,
      builder: (hovering) => InputDecorator(
        isHovering: hovering,
        isEmpty: selected == null && noneTitle == null,
        decoration: InputDecoration(
          labelText: showLabel ? label : null,
          helperText: helperText,
          helperMaxLines: 3,
          errorText: errorText,
          enabled: enabled,
          prefixIcon: Icon(
            selected == null && noneTitle != null
                ? noneIcon
                : selected?.icon ?? icon,
          ),
          suffixIcon: const Icon(Icons.unfold_more_rounded, size: 20),
        ),
        child: Text(
          selected?.title ?? noneTitle ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

/// A field that opens something when pressed. It tells its decorator when
/// the pointer is over it, so it shows the hover of a text field; the ink of
/// the press alone would be painted under the field's fill and stay unseen.
class _HoverField extends StatefulWidget {
  const _HoverField({
    required this.fieldKey,
    required this.onTap,
    required this.builder,
  });

  final Key fieldKey;
  final VoidCallback? onTap;
  final Widget Function(bool hovering) builder;

  @override
  State<_HoverField> createState() => _HoverFieldState();
}

class _HoverFieldState extends State<_HoverField> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) => InkWell(
    key: widget.fieldKey,
    borderRadius: BorderRadius.circular(14),
    hoverColor: Colors.transparent,
    onTap: widget.onTap,
    onHover: (hovering) {
      if (hovering != _hovering) setState(() => _hovering = hovering);
    },
    child: widget.builder(_hovering && widget.onTap != null),
  );
}

class _OptionPickerDialog extends StatefulWidget {
  const _OptionPickerDialog({required this.picker});

  final OptionPicker picker;

  @override
  State<_OptionPickerDialog> createState() => _OptionPickerDialogState();
}

class _OptionPickerDialogState extends State<_OptionPickerDialog> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _initials(String title) {
    final letters = title.trim().replaceAll(RegExp(r'\s+'), '');
    return (letters.length <= 2 ? letters : letters.substring(0, 2))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final picker = widget.picker;
    final theme = compactSurfaceTheme(Theme.of(context));
    final colors = theme.colorScheme;
    final s = S.of(context);
    final prefix = picker.keyPrefix;
    final terms = _search.text
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList(growable: false);
    bool matches(String text) {
      final haystack = text.toLowerCase();
      return terms.every(haystack.contains);
    }

    final noneTitle = picker.noneTitle;
    final showNone =
        noneTitle != null && matches('$noneTitle ${picker.noneSubtitle}');
    final found = picker.options
        .where((option) => matches('${option.title} ${option.details}'))
        .toList(growable: false);
    final rows = <Widget>[
      if (showNone)
        _PickerRow(
          key: ValueKey('$prefix-option-none'),
          avatar: Icon(picker.noneIcon, size: 20),
          title: noneTitle,
          details: picker.noneSubtitle,
          selected: picker.value == null,
          onTap: () => Navigator.pop(context, (id: null)),
        ),
      for (final option in found)
        _PickerRow(
          key: ValueKey('$prefix-option-${option.id}'),
          avatar: option.icon == null
              ? Text(_initials(option.title))
              : Icon(option.icon, size: 20),
          title: option.title,
          details: option.details,
          selected: option.id == picker.value,
          onTap: () => Navigator.pop(context, (id: option.id)),
        ),
    ];
    return Theme(
      data: theme,
      child: Dialog(
        key: ValueKey('$prefix-panel'),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 520,
          height: 560,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        picker.label,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  key: ValueKey('$prefix-search'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) {
                    if (!showNone && found.length == 1) {
                      Navigator.pop(context, (id: found.single.id));
                    }
                  },
                  decoration: InputDecoration(
                    hintText: picker.searchHint ?? s.pickerSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: s.adminClearSearch,
                            onPressed: () => setState(_search.clear),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            picker.emptyText ?? s.pickerSearchEmpty,
                            key: ValueKey('$prefix-empty'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(8),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: rows.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 2),
                        itemBuilder: (_, index) => rows[index],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    super.key,
    required this.avatar,
    required this.title,
    required this.details,
    required this.selected,
    required this.onTap,
  });

  final Widget avatar;
  final String title;
  final String details;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = selected ? colors.onPrimary : colors.primary;
    return Material(
      color: selected ? colors.primaryContainer : Colors.transparent,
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
                  foregroundColor: foreground,
                  child: DefaultTextStyle.merge(
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: foreground,
                    ),
                    child: IconTheme.merge(
                      data: IconThemeData(color: foreground),
                      child: avatar,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: selected
                              ? colors.onPrimaryContainer
                              : colors.onSurface,
                        ),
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
