import 'package:flutter/material.dart';

import '../../localization/app_localizations.dart';
import '../theme/surface_theme.dart';
import 'admin_components.dart';

/// Asks for a time, typed in on a 24-hour clock - the clock every time in
/// transport is shown on. A device set to a 12-hour clock would otherwise
/// refuse an hour past noon.
Future<TimeOfDay?> showClockPicker(BuildContext context, TimeOfDay initial) =>
    showTimePicker(
      context: context,
      initialTime: initial,
      initialEntryMode: TimePickerEntryMode.input,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );

/// Bounded form surface: only the body scrolls, actions remain above the keyboard.
class TransportEditorDialog extends StatelessWidget {
  const TransportEditorDialog({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    required this.saving,
    required this.onSave,
    this.error,
    this.width = 760,
  });
  final String title, subtitle;
  final IconData icon;
  final Widget child;
  final bool saving;
  final VoidCallback? onSave;
  final String? error;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = compactSurfaceTheme(Theme.of(context));
    return PopScope(
      canPop: !saving,
      child: Theme(
        data: theme,
        child: Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width, maxHeight: 820),
            child: SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
                    child: Row(
                      children: [
                        AdminIconBadge(icon: icon),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: theme.textTheme.titleLarge),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).closeButtonTooltip,
                          onPressed: saving
                              ? null
                              : () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AbsorbPointer(absorbing: saving, child: child),
                          if (error != null) ...[
                            const SizedBox(height: 16),
                            Semantics(
                              liveRegion: true,
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  error!,
                                  style: TextStyle(
                                    color: theme.colorScheme.onErrorContainer,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: saving
                                ? null
                                : () => Navigator.pop(context),
                            child: Text(S.of(context).m62),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: saving ? null : onSave,
                            icon: saving
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.check_rounded, size: 18),
                            label: Text(S.of(context).m105),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TransportFormSection extends StatelessWidget {
  const TransportFormSection({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
  });
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleSmall),
          ),
        ],
      ),
      const SizedBox(height: 14),
      ...children,
    ],
  );
}

class TransportChoice {
  const TransportChoice({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.searchText = '',
    this.icon = Icons.label_outline_rounded,
  });
  final String id, title, subtitle, searchText;
  final IconData icon;
}

/// The selected ID is independent of the search text; closing search never clears it.
class TransportSearchField extends StatelessWidget {
  const TransportSearchField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.choices,
    required this.value,
    required this.onChanged,
    this.requiredMessage,
  });
  final String label, hint;
  final IconData icon;
  final List<TransportChoice> choices;
  final String? value, requiredMessage;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = choices.where((c) => c.id == value).firstOrNull;
    return FormField<String>(
      key: ValueKey('$label:$value'),
      initialValue: selected?.id,
      validator: (value) =>
          requiredMessage != null && value == null ? requiredMessage : null,
      builder: (state) => Semantics(
        button: true,
        enabled: onChanged != null,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onChanged == null
              ? null
              : () async {
                  FocusScope.of(context).unfocus();
                  final id = await showDialog<String>(
                    context: context,
                    builder: (_) => _TransportChoiceDialog(
                      title: label,
                      hint: hint,
                      choices: choices,
                      value: value,
                    ),
                  );
                  if (id != null && context.mounted) onChanged?.call(id);
                },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 70),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: label,
                errorText: state.errorText,
                enabled: onChanged != null,
                prefixIcon: Icon(icon, size: 20),
                suffixIcon: const Icon(Icons.unfold_more_rounded, size: 20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    selected?.title ?? hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: selected == null
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : null,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    selected != null && selected.subtitle.isNotEmpty
                        ? selected.subtitle
                        : '\u00A0',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TransportChoiceDialog extends StatefulWidget {
  const _TransportChoiceDialog({
    required this.title,
    required this.hint,
    required this.choices,
    required this.value,
  });
  final String title, hint;
  final List<TransportChoice> choices;
  final String? value;
  @override
  State<_TransportChoiceDialog> createState() => _TransportChoiceDialogState();
}

class _TransportChoiceDialogState extends State<_TransportChoiceDialog> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = compactSurfaceTheme(Theme.of(context));
    final words = _search.text.toLowerCase().trim().split(RegExp(r'\s+'));
    final choices = widget.choices.where((choice) {
      final text = '${choice.title} ${choice.subtitle} ${choice.searchText}'
          .toLowerCase();
      return words.every(text.contains);
    }).toList();
    return Theme(
      data: theme,
      child: Dialog(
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
                        widget.title,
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
                  controller: _search,
                  autofocus: MediaQuery.sizeOf(context).width >= 720,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) {
                    if (choices.length == 1) {
                      Navigator.pop(context, choices.single.id);
                    }
                  },
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: S.of(context).adminClearSearch,
                            onPressed: () => setState(_search.clear),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: choices.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(S.of(context).m39),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(8),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: choices.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(height: 4),
                        itemBuilder: (context, index) {
                          final choice = choices[index];
                          final selected = choice.id == widget.value;
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            selected: selected,
                            selectedTileColor: theme
                                .colorScheme
                                .primaryContainer
                                .withValues(alpha: .5),
                            leading: AdminIconBadge(
                              icon: choice.icon,
                              size: 36,
                            ),
                            title: Text(choice.title),
                            subtitle: choice.subtitle.isEmpty
                                ? null
                                : Text(choice.subtitle),
                            trailing: selected
                                ? const Icon(Icons.check_circle_rounded)
                                : null,
                            onTap: () => Navigator.pop(context, choice.id),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
