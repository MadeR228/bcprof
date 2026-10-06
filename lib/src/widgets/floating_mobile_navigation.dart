import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// The same floating glass bar for every mobile role: icons only, with the
/// selected destination's cell tinted. Transparent margins let the extended Scaffold body remain visible
/// and scrollable behind the bar.
class FloatingMobileNavigation extends StatelessWidget {
  const FloatingMobileNavigation({super.key, required this.child});

  /// The [NavigationBar] that owns destinations, selection and semantics.
  final NavigationBar child;

  static const _height = 70.0;
  static const _margin = 16.0;

  /// Selection always animates, also when the system asks to reduce motion:
  /// the change is a short colour and size cue, not movement across the
  /// screen.
  static const transition = Duration(milliseconds: 300);

  /// The brand tint behind the selected destination.
  static Color selectedCellColor(ThemeData theme) =>
      theme.brightness == Brightness.dark
      ? const Color(0xFF4C1D95)
      : const Color(0xFFEDE9FE);

  /// The colour of the selected destination's icon.
  static Color selectedIconColor(ThemeData theme) =>
      theme.brightness == Brightness.dark
      ? const Color(0xFFEDE9FE)
      : const Color(0xFF6D28D9);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final safe = MediaQuery.viewPaddingOf(context);
    const radius = BorderRadius.all(Radius.circular(24));
    return Padding(
      key: const ValueKey('mobile-floating-navigation'),
      padding: EdgeInsets.fromLTRB(
        _margin + safe.left,
        _margin,
        _margin + safe.right,
        _margin + safe.bottom,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            key: const ValueKey('mobile-navigation-surface'),
            height: _height,
            decoration: BoxDecoration(
              // A light, nearly opaque glass over the page.
              color: colors.surface.withValues(alpha: dark ? .94 : .92),
              borderRadius: radius,
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Stack(
              children: [
                // Each cell fades its own tint in and out.
                Positioned.fill(
                  child: Row(
                    children: [
                      for (var i = 0; i < child.destinations.length; i++)
                        Expanded(
                          child: AnimatedContainer(
                            key: ValueKey('mobile-navigation-cell-$i'),
                            duration: transition,
                            curve: Curves.easeOut,
                            margin: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: i == child.selectedIndex
                                  ? selectedCellColor(theme)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                NavigationBarTheme(
                  data: const NavigationBarThemeData(
                    height: _height - 3,
                    elevation: 0,
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    // The bar tints the selected cell itself.
                    indicatorColor: Colors.transparent,
                    overlayColor: WidgetStatePropertyAll(Colors.transparent),
                    labelBehavior:
                        NavigationDestinationLabelBehavior.alwaysHide,
                  ),
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    removeBottom: true,
                    child: child,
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

/// A destination icon of the floating bar. Idle icons are small; the selected
/// one grows and takes the brand colour while the bar tints its cell. The
/// destination's label is not drawn and remains the tooltip and the
/// screen-reader name.
class FloatingNavigationIcon extends StatelessWidget {
  const FloatingNavigationIcon({
    super.key,
    required this.icon,
    this.selected = false,
    this.showBadge = false,
  });

  final IconData icon;
  final bool selected;

  /// Marks pending items; anchored to the icon slot.
  final bool showBadge;

  static const idleSize = 22.0;
  static const selectedSize = 30.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Badge(
      isLabelVisible: showBadge,
      // A fixed slot keeps the badge and neighbours still while the icon grows.
      child: SizedBox.square(
        dimension: selectedSize + 2,
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: selected ? 1 : 0),
            duration: FloatingMobileNavigation.transition,
            curve: Curves.easeOut,
            builder: (context, progress, _) => Icon(
              icon,
              key: const ValueKey('mobile-navigation-icon'),
              size: idleSize + (selectedSize - idleSize) * progress,
              weight: 500,
              color: Color.lerp(
                colors.onSurfaceVariant,
                FloatingMobileNavigation.selectedIconColor(Theme.of(context)),
                progress,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
