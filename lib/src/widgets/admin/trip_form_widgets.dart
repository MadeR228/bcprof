import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import '../theme/surface_theme.dart';
import 'transport_editor_widgets.dart';

// The colours of the summary card on top of a trip window: those of the
// shift card a worker sees.
const _heroFill = Color(0xFF4C1D95);
const _heroSoft = Color(0xFFDDD6FE);

/// Whether the windows of a trip are laid out for a phone: the whole screen,
/// everything in one column.
bool tripFormIsPhone(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 720;

/// Whether a trip window has room for two columns side by side.
bool tripFormIsWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 1000;

/// The line between the rows of a list in a trip window, lighter than the
/// border of a field.
Color tripFormHairline(ColorScheme colors) =>
    Color.lerp(colors.outlineVariant, colors.surface, .4)!;

/// The text of a field in a trip window.
const tripFieldText = TextStyle(fontSize: 15, height: 20 / 15);

/// A note under a field or beside a button.
TextStyle tripHintText(ColorScheme colors) =>
    TextStyle(fontSize: 13, height: 17 / 13, color: colors.onSurfaceVariant);

/// Every field of a form window (a trip, an announcement): 48 high, its
/// label above it.
ThemeData tripFormTheme(ThemeData base) {
  final theme = compactSurfaceTheme(base);
  final colors = theme.colorScheme;
  OutlineInputBorder outline(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  return theme.copyWith(
    inputDecorationTheme: theme.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: colors.surface,
      isDense: true,
      constraints: const BoxConstraints(minHeight: 48),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: tripFieldText.copyWith(color: colors.onSurfaceVariant),
      border: outline(colors.outlineVariant),
      enabledBorder: outline(colors.outlineVariant),
      disabledBorder: outline(colors.outlineVariant.withValues(alpha: .6)),
      focusedBorder: outline(colors.primary, 2),
      errorBorder: outline(colors.error),
      focusedErrorBorder: outline(colors.error, 2),
      helperMaxLines: 3,
      errorMaxLines: 3,
    ),
  );
}

/// What the summary card of a trip window says: a figure, what the trip is,
/// and one more fact on the right.
class TripHero {
  const TripHero({
    required this.figureLabel,
    required this.figure,
    required this.label,
    required this.text,
    required this.sideLabel,
    required this.side,
    this.phoneFigure,
    this.phoneText,
  });

  final String figureLabel, figure, label, text, sideLabel, side;

  /// The figure on a phone, where it stands without its label.
  final String? phoneFigure;

  /// [text] made shorter for the width of a phone.
  final String? phoneText;
}

/// The window a trip is created and edited in: a title, a summary of what
/// has been entered, the form, and the actions under it. In a browser it is
/// a wide dialog; on a phone it takes the whole screen. Only the form
/// scrolls, so the actions stay above the keyboard.
class TripFormDialog extends StatelessWidget {
  const TripFormDialog({
    super.key,
    required this.title,
    required this.icon,
    required this.saveLabel,
    required this.saving,
    required this.onSave,
    required this.child,
    this.hero,
    this.above,
    this.error,
    this.notice,
    this.width = 1040,
  });

  final String title;
  final IconData icon;
  final TripHero? hero;

  /// Stands between the title and the summary.
  final Widget? above;
  final Widget child;
  final String saveLabel;
  final bool saving;
  final VoidCallback? onSave;

  /// Why the window was not saved.
  final String? error;

  /// Something to look at that does not keep the window from being saved.
  final String? notice;
  final double width;

  @override
  Widget build(BuildContext context) => Theme(
    data: tripFormTheme(Theme.of(context)),
    child: Builder(builder: _dialog),
  );

  Widget _dialog(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final phone = tripFormIsPhone(context);
    final side = phone ? 16.0 : 24.0;
    final message = error ?? notice;

    final header = Padding(
      padding: phone
          ? const EdgeInsets.fromLTRB(16, 16, 8, 14)
          : const EdgeInsets.fromLTRB(24, 20, 16, 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 22, color: colors.onPrimaryContainer),
          ),
          SizedBox(width: phone ? 12 : 14),
          Expanded(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: phone ? 18 : 20,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
          ),
          IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: saving ? null : () => Navigator.pop(context),
            constraints: const BoxConstraints.tightFor(width: 44, height: 44),
            iconSize: 20,
            color: colors.onSurfaceVariant,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );

    final top = <Widget>[
      if (above case final above?)
        Padding(
          padding: EdgeInsets.fromLTRB(side, 0, side, phone ? 14 : 16),
          child: phone
              ? above
              : Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(width: 480, child: above),
                ),
        ),
      if (hero case final hero?)
        Padding(
          padding: EdgeInsets.fromLTRB(side, 0, side, phone ? 18 : 20),
          // In two rows wherever its three parts have no room in one.
          child: _HeroCard(hero: hero, phone: !tripFormIsWide(context)),
        ),
    ];
    final form = Padding(
      padding: EdgeInsets.fromLTRB(side, 0, side, phone ? 20 : 24),
      child: AbsorbPointer(absorbing: saving, child: child),
    );

    final cancel = TextButton(
      key: const ValueKey('trip-form-cancel'),
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      onPressed: saving ? null : () => Navigator.pop(context),
      child: Text(s.m62),
    );
    final save = FilledButton(
      key: const ValueKey('trip-form-save'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      onPressed: saving ? null : onSave,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (saving) ...[
            const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Text(
              saveLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
    final said = message == null
        ? null
        : Semantics(
            liveRegion: true,
            child: Text(
              message,
              key: const ValueKey('trip-form-message'),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                height: 18 / 14,
                color: colors.error,
              ),
            ),
          );
    final footer = Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tripFormHairline(colors))),
      ),
      padding: phone
          ? const EdgeInsets.fromLTRB(16, 14, 16, 18)
          : const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: phone
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (said != null) ...[said, const SizedBox(height: 10)],
                save,
                const SizedBox(height: 10),
                cancel,
              ],
            )
          : Row(
              children: [
                Expanded(child: said ?? const SizedBox.shrink()),
                const SizedBox(width: 12),
                cancel,
                const SizedBox(width: 12),
                save,
              ],
            ),
    );

    if (phone) {
      // The summary scrolls away with the form: a phone has no room to
      // keep it in sight above the keyboard.
      return PopScope(
        canPop: !saving,
        child: Dialog.fullscreen(
          backgroundColor: colors.surface,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [...top, form],
                    ),
                  ),
                ),
                footer,
              ],
            ),
          ),
        ),
      );
    }
    return PopScope(
      canPop: !saving,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: theme.brightness == Brightness.dark
              ? BorderSide(color: colors.outlineVariant)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: SizedBox(
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                ...top,
                Flexible(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: form,
                  ),
                ),
                footer,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.hero, required this.phone});

  final TripHero hero;
  final bool phone;

  @override
  Widget build(BuildContext context) {
    const label = TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
      letterSpacing: .5,
      color: _heroSoft,
    );
    const value = TextStyle(
      fontSize: 18,
      height: 22 / 18,
      fontWeight: FontWeight.w700,
      color: Colors.white,
    );
    final decoration = BoxDecoration(
      color: _heroFill,
      borderRadius: BorderRadius.circular(18),
    );
    if (phone) {
      return Container(
        key: const ValueKey('trip-form-hero'),
        decoration: decoration,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // The figure takes the room the words beside it leave, and
                // is drawn smaller rather than cut short.
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      hero.phoneFigure ?? hero.figure,
                      style: const TextStyle(
                        fontSize: 24,
                        height: 28 / 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: Text(
                    hero.label,
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 16 / 13,
                      fontWeight: FontWeight.w600,
                      color: _heroSoft,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    hero.phoneText ?? hero.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 18 / 14,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    hero.side,
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 18 / 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
    Widget part(
      String name,
      String text, {
      TextStyle style = value,
      CrossAxisAlignment align = CrossAxisAlignment.start,
    }) => Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: align,
      children: [
        Text(
          name.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: label,
        ),
        const SizedBox(height: 3),
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
      ],
    );
    return Container(
      key: const ValueKey('trip-form-hero'),
      decoration: decoration,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: IntrinsicHeight(
        child: Row(
          children: [
            part(
              hero.figureLabel,
              hero.figure,
              style: const TextStyle(
                fontSize: 26,
                height: 30 / 26,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 24),
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: Colors.white.withValues(alpha: .22),
            ),
            const SizedBox(width: 24),
            Expanded(child: part(hero.label, hero.text)),
            const SizedBox(width: 24),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: part(
                hero.sideLabel,
                hero.side,
                align: CrossAxisAlignment.end,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The upper-case heading of a part of a trip window, with something said
/// at its right edge.
class TripSectionHeading extends StatelessWidget {
  const TripSectionHeading(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final title = Text(
      text.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        letterSpacing: .5,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
    final trailing = this.trailing;
    return SizedBox(
      height: 16,
      child: Row(
        children: trailing == null
            ? [Expanded(child: title)]
            // The heading is said whole; what follows it takes the room
            // that is left and keeps to the right edge.
            : [
                title,
                const SizedBox(width: 10),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: trailing,
                  ),
                ),
              ],
      ),
    );
  }
}

/// A part of a trip window: its heading and what stands under it.
class TripSection extends StatelessWidget {
  const TripSection({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
  });

  final String title;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      TripSectionHeading(title, trailing: trailing),
      for (final child in children) ...[const SizedBox(height: 10), child],
    ],
  );
}

/// A field with its label above it.
class TripLabeled extends StatelessWidget {
  const TripLabeled({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          height: 16 / 13,
          fontWeight: FontWeight.w500,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 6),
      child,
    ],
  );
}

/// Fields side by side, each as wide as the others.
class TripFieldRow extends StatelessWidget {
  const TripFieldRow({super.key, required this.children, this.gap = 12});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      for (final (index, child) in children.indexed) ...[
        if (index > 0) SizedBox(width: gap),
        Expanded(child: child),
      ],
    ],
  );
}

/// Two parts of a trip window side by side.
class TripColumns extends StatelessWidget {
  const TripColumns({super.key, required this.left, required this.right});

  final Widget left, right;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: left),
      const SizedBox(width: 32),
      Expanded(child: right),
    ],
  );
}

/// A field that opens something: a calendar, a clock, a list to choose from.
class TripOpener extends StatelessWidget {
  const TripOpener({
    super.key,
    required this.text,
    required this.onTap,
    this.icon,
    this.detail,
    this.trailing,
    this.muted = false,
    this.strong = false,
    this.chevron = false,
    this.invalid = false,
  });

  final String text;

  /// Null shows the value without letting it be changed.
  final VoidCallback? onTap;
  final IconData? icon;

  /// Said at the right of the field, in smaller letters.
  final String? detail;
  final Widget? trailing;

  /// Nothing is chosen: [text] only says what the field is for.
  final bool muted;
  final bool strong;

  /// The field opens a list.
  final bool chevron;
  final bool invalid;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final faded = colors.onSurfaceVariant;
    return Semantics(
      button: onTap != null,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: invalid ? colors.error : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: EdgeInsets.only(
                left: 14,
                right: trailing == null ? 14 : 2,
              ),
              child: Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: faded),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tripFieldText.copyWith(
                        fontWeight: strong
                            ? FontWeight.w600
                            : muted
                            ? FontWeight.w400
                            : FontWeight.w500,
                        color: muted ? faded : colors.onSurface,
                      ),
                    ),
                  ),
                  if (detail case final detail? when detail.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 170),
                      child: Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: faded),
                      ),
                    ),
                  ],
                  if (chevron) ...[
                    const SizedBox(width: 10),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: faded,
                    ),
                  ],
                  ?trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A field that is filled in from a list with a search. The chosen id is
/// independent of the search text; closing the list never clears it.
class TripChoiceField extends StatelessWidget {
  const TripChoiceField({
    super.key,
    required this.title,
    required this.searchHint,
    required this.choices,
    required this.value,
    required this.onChanged,
    this.icon,
    this.text,
    this.detail,
    this.placeholder,
    this.requiredMessage,
  });

  /// Names the window of choices.
  final String title;
  final String searchHint;
  final List<TransportChoice> choices;
  final String? value;
  final ValueChanged<String>? onChanged;
  final IconData? icon;

  /// What the closed field says of the choice; its title when left out.
  final String? text;
  final String? detail;

  /// Said while nothing is chosen.
  final String? placeholder;
  final String? requiredMessage;

  @override
  Widget build(BuildContext context) {
    final selected = choices.where((choice) => choice.id == value).firstOrNull;
    final colors = Theme.of(context).colorScheme;
    return FormField<String>(
      key: ValueKey('$title:$value'),
      initialValue: selected?.id,
      validator: (value) =>
          requiredMessage != null && value == null ? requiredMessage : null,
      builder: (state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TripOpener(
            icon: icon,
            text: selected == null
                ? placeholder ?? searchHint
                : text ?? selected.title,
            detail: selected == null ? null : detail,
            muted: selected == null,
            chevron: true,
            invalid: state.hasError,
            onTap: onChanged == null
                ? null
                : () async {
                    FocusScope.of(context).unfocus();
                    final id = await showTransportChoice(
                      context,
                      title: title,
                      hint: searchHint,
                      choices: choices,
                      value: value,
                    );
                    if (id != null && context.mounted) onChanged?.call(id);
                  },
          ),
          if (state.errorText case final error?)
            Padding(
              padding: const EdgeInsets.only(left: 14, top: 6),
              child: Text(
                error,
                style: TextStyle(fontSize: 12, color: colors.error),
              ),
            ),
        ],
      ),
    );
  }
}

/// A choice between two or three things that stand side by side.
class TripSwitch<T> extends StatelessWidget {
  const TripSwitch({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final (index, (option, label)) in options.indexed) ...[
            if (index > 0) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                button: true,
                selected: option == value,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: option == value ? colors.surface : null,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: option == value
                        ? const [
                            BoxShadow(
                              color: Color(0x291E1428),
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    borderRadius: BorderRadius.circular(9),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onChanged == null || option == value
                          ? null
                          : () => onChanged!(option),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: option == value
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: option == value
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The button that adds a row to a list of a trip window.
class TripAddButton extends StatelessWidget {
  const TripAddButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.wide = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Takes the whole width, its words in the middle.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tone = colors.primary.withValues(alpha: onPressed == null ? .4 : 1);
    return CustomPaint(
      foregroundPainter: _DashedBorder(
        color: Color.lerp(colors.outlineVariant, colors.outline, .5)!,
        radius: 12,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_rounded, size: 18, color: tone),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tone,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.5),
          Radius.circular(radius),
        ),
      );
    const dash = 5.0, gap = 4.0;
    for (final metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += dash + gap) {
        canvas.drawPath(metric.extractPath(at, at + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) =>
      old.color != color || old.radius != radius;
}

/// The frame of a list in a trip window.
class TripBox extends StatelessWidget {
  const TripBox({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        border: Border.all(color: tripFormHairline(colors)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

/// A short mark at the right of a row.
class TripPill extends StatelessWidget {
  const TripPill({
    super.key,
    required this.text,
    required this.fill,
    required this.color,
    this.height = 28,
  });

  final String text;
  final Color fill, color;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(height / 2),
    ),
    child: Center(
      widthFactor: 1,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    ),
  );
}

/// How much of a bus is taken.
class TripSeatsBar extends StatelessWidget {
  const TripSeatsBar({super.key, required this.taken, required this.seats});

  final int taken;

  /// Null while no bus is chosen.
  final int? seats;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final seats = this.seats;
    final share = seats == null || seats <= 0
        ? 0.0
        : (taken / seats).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: ColoredBox(
          color: tripFormHairline(colors),
          child: FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: share,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: seats != null && taken > seats
                    ? colors.error
                    : colors.primary,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The hours of a shift, such as `06:00–14:30`.
String shiftHours(ShiftType shift) =>
    shift.scheduleLabel.replaceAll(' — ', '–');

/// What a kind of vehicle is called.
String vehicleKindLabel(S s, String kind) => switch (kind) {
  'bus' => s.m409,
  'minibus' => s.transportMinibus,
  'car' => s.transportCar,
  _ => kind,
};

/// The period a trip runs in, in words: `с 19 октября, без срока`.
String tripValidityWords(
  BuildContext context,
  DateTime from,
  DateTime? until, {
  bool sayNoEnd = true,
}) {
  final s = S.of(context);
  final day = DateFormat(
    'd MMMM',
    Localizations.localeOf(context).languageCode,
  );
  final start = s.tripSeriesFrom(day.format(from));
  if (until != null) return '$start ${s.tripSeriesUntil(day.format(until))}';
  return sayNoEnd ? '$start, ${s.tripSeriesNoEnd.toLowerCase()}' : start;
}

/// The field the workplace of a trip is chosen in.
Widget tripWorkplaceField(
  BuildContext context, {
  required Key key,
  required List<Workplace> workplaces,
  required String? value,
  required ValueChanged<String>? onChanged,
  bool withIcon = true,
}) {
  final s = S.of(context);
  final chosen = workplaces.where((item) => item.id == value).firstOrNull;
  Iterable<String> filled(List<String?> parts) =>
      parts.whereType<String>().where((part) => part.isNotEmpty);
  return TripLabeled(
    label: s.tripWorkplace,
    child: TripChoiceField(
      key: key,
      title: s.tripWorkplace,
      searchHint: s.tripWorkplaceSearch,
      icon: withIcon ? Icons.factory_outlined : null,
      value: value,
      text: chosen == null
          ? null
          : filled([chosen.name, chosen.city]).join(' · '),
      placeholder: s.tripWorkplaceRequired,
      requiredMessage: s.tripWorkplaceRequired,
      choices: [
        for (final item in workplaces)
          TransportChoice(
            id: item.id,
            title: item.name,
            subtitle: filled([item.address, item.city]).join(', '),
            icon: Icons.factory_outlined,
          ),
      ],
      onChanged: onChanged,
    ),
  );
}

/// The field the driver of a trip is chosen in. [noDrivers] says under it
/// that there is nobody to choose.
Widget tripDriverField(
  BuildContext context, {
  required Key key,
  required List<AppUser> drivers,
  required String? value,
  required ValueChanged<String>? onChanged,
  bool noDrivers = false,
}) {
  final s = S.of(context);
  return TripLabeled(
    label: s.m177,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TripChoiceField(
          key: key,
          title: s.m177,
          searchHint: s.transportDriverSearch,
          icon: Icons.person_outline_rounded,
          value: value,
          placeholder: s.m407,
          requiredMessage: s.m407,
          choices: [
            for (final driver in drivers)
              TransportChoice(
                id: driver.id,
                title: driver.displayName,
                subtitle:
                    '@${driver.login}${driver.city == null ? '' : ' · ${driver.city}'}',
                searchText: driver.city ?? '',
                icon: Icons.person_outline_rounded,
              ),
          ],
          onChanged: onChanged,
        ),
        if (noDrivers)
          Padding(
            padding: const EdgeInsets.only(left: 14, top: 6),
            child: Text(
              s.m408,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
      ],
    ),
  );
}

/// The field the bus of a trip is chosen in; its seats stand at the right,
/// and where there is room its plate after them.
Widget tripVehicleField(
  BuildContext context, {
  required Key key,
  required List<Vehicle> vehicles,
  required String? value,
  required ValueChanged<String>? onChanged,
  bool withPlate = true,
}) {
  final s = S.of(context);
  final chosen = vehicles.where((item) => item.id == value).firstOrNull;
  return TripLabeled(
    label: s.m409,
    child: TripChoiceField(
      key: key,
      title: s.m409,
      searchHint: s.transportVehicleSearch,
      icon: Icons.directions_bus_outlined,
      value: value,
      detail: chosen == null
          ? null
          : [
              s.vehicleSeats(chosen.capacity),
              if (withPlate && chosen.registrationPlate.isNotEmpty)
                chosen.registrationPlate,
            ].join(' · '),
      placeholder: s.m410,
      requiredMessage: s.m410,
      choices: [
        for (final item in vehicles)
          TransportChoice(
            id: item.id,
            title: item.displayName,
            subtitle: s.vehicleDetails(
              vehicleKindLabel(s, item.kind),
              item.capacity,
            ),
            searchText: item.kind,
            icon: Icons.directions_bus_outlined,
          ),
      ],
      onChanged: onChanged,
    ),
  );
}
