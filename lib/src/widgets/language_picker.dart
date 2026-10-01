import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';
import 'theme/surface_theme.dart';

Map<String, String> languageNames(S s) => {
  'ru': s.russian,
  'cs': s.czech,
  'uk': s.ukrainian,
  'en': s.english,
};

Future<String?> showLanguagePicker(
  BuildContext context, {
  required String selectedLanguage,
}) {
  FocusScope.of(context).unfocus();
  return showDialog<String>(
    context: context,
    builder: (context) => Theme(
      data: compactSurfaceTheme(Theme.of(context)),
      child: LanguagePickerDialog(selectedLanguage: selectedLanguage),
    ),
  );
}

class LanguagePickerDialog extends StatelessWidget {
  const LanguagePickerDialog({super.key, required this.selectedLanguage});
  final String selectedLanguage;
  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Dialog(
      key: const ValueKey('language-dialog'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 400),
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
            child: Row(
              children: [
                Icon(Icons.translate_rounded, color: colors.primary, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    namesRoute: true,
                    child: Text(s.language, style: theme.textTheme.titleLarge),
                  ),
                ),
                IconButton(
                  key: const ValueKey('language-close'),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in languageNames(s).entries)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Semantics(
                        key: ValueKey('language-${entry.key}'),
                        button: true,
                        selected: selectedLanguage == entry.key,
                        inMutuallyExclusiveGroup: true,
                        child: Material(
                          color: selectedLanguage == entry.key
                              ? colors.primary.withValues(alpha: .12)
                              : colors.onSurface.withValues(alpha: .035),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: selectedLanguage == entry.key
                                  ? colors.primary.withValues(alpha: .35)
                                  : Colors.transparent,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => Navigator.pop(context, entry.key),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 56),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 32,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: colors.surface,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: ExcludeSemantics(
                                        child: Text(
                                          entry.key.toUpperCase(),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: colors.primary,
                                              ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        entry.value,
                                        style: theme.textTheme.bodyLarge
                                            ?.copyWith(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Icon(
                                      selectedLanguage == entry.key
                                          ? Icons.check_circle_rounded
                                          : Icons.circle_outlined,
                                      size: 22,
                                      color: selectedLanguage == entry.key
                                          ? colors.primary
                                          : colors.outlineVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
