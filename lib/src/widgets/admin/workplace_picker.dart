import 'package:flutter/material.dart';

import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import 'option_picker.dart';

/// "City · address" of a workplace, or an empty string when neither is known.
String workplaceDetails(Workplace workplace) =>
    [workplace.city, workplace.address]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' · ');

/// An [OptionPicker] of workplaces, searched by name, city and address. An
/// empty [value] is the [allTitle] row.
class WorkplacePicker extends StatelessWidget {
  const WorkplacePicker({
    super.key,
    required this.workplaces,
    required this.value,
    required this.onChanged,
    required this.label,
    required this.allTitle,
    required this.allSubtitle,
    this.allIcon = Icons.public_rounded,
    this.enabled = true,
    this.showLabel = true,
  });

  final List<Workplace> workplaces;

  /// The chosen workplace id, or an empty string for the [allTitle] row.
  final String value;
  final ValueChanged<String> onChanged;
  final String label;
  final String allTitle;
  final String allSubtitle;
  final IconData allIcon;
  final bool enabled;

  /// See [OptionPicker.showLabel].
  final bool showLabel;

  @override
  Widget build(BuildContext context) => OptionPicker(
    keyPrefix: 'workplace-picker',
    options: [
      for (final workplace in workplaces)
        PickerOption(
          id: workplace.id,
          title: workplace.name,
          details: workplaceDetails(workplace),
        ),
    ],
    value: value.isEmpty ? null : value,
    label: label,
    icon: Icons.apartment_outlined,
    noneTitle: allTitle,
    noneSubtitle: allSubtitle,
    noneIcon: allIcon,
    searchHint: S.of(context).workplaceSearchHint,
    emptyText: S.of(context).workplaceSearchEmpty,
    enabled: enabled,
    showLabel: showLabel,
    onChanged: (id) => onChanged(id ?? ''),
  );
}
