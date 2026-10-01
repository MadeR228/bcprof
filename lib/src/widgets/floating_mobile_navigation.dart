import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'theme/theme.dart';

/// The same floating dock for every mobile role. Its transparent margins let
/// the extended Scaffold body remain visible and scrollable behind the dock.
class FloatingMobileNavigation extends StatelessWidget {
  const FloatingMobileNavigation({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final safe = MediaQuery.viewPaddingOf(context);
    const radius = BorderRadius.all(Radius.circular(24));
    final tint = colors.primary.withValues(alpha: dark ? .06 : .025);
    return Padding(
      key: const ValueKey('mobile-floating-navigation'),
      padding: EdgeInsets.fromLTRB(
        18 + safe.left,
        8,
        18 + safe.right,
        16 + safe.bottom,
      ),
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: DecoratedBox(
            key: const ValueKey('mobile-navigation-surface'),
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? .38 : .08),
                  blurRadius: 28,
                  spreadRadius: -4,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: colors.primary.withValues(alpha: dark ? .07 : .04),
                  blurRadius: 12,
                  spreadRadius: -2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.alphaBlend(
                          tint,
                          colors.surface,
                        ).withValues(alpha: .97),
                        colors.surface.withValues(alpha: .94),
                      ],
                    ),
                    borderRadius: radius,
                    border: Border.all(
                      color: dark
                          ? colors.onSurface.withValues(alpha: .12)
                          : colors.outlineVariant.withValues(alpha: .65),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: NavigationBarTheme(
                      data: NavigationBarThemeData(
                        height: 64,
                        elevation: 0,
                        backgroundColor: Colors.transparent,
                        surfaceTintColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        indicatorColor: Colors.transparent,
                        labelBehavior:
                            NavigationDestinationLabelBehavior.alwaysHide,
                        iconTheme: WidgetStatePropertyAll(
                          IconThemeData(
                            size: 23,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      child: MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        removeBottom: true,
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FloatingNavigationIcon extends StatelessWidget {
  const FloatingNavigationIcon({
    super.key,
    required this.icon,
    this.selected = false,
  });

  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        gradient: selected
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? const [Color(0xFF8B5CF6), BcPalette.brandPurple]
                    : [
                        Color.lerp(colors.primary, colors.surface, .08)!,
                        colors.primary,
                      ],
              )
            : null,
        color: selected ? null : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected
              ? Colors.white.withValues(alpha: dark ? .22 : .18)
              : Colors.transparent,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: (dark ? BcPalette.brandPurple : colors.primary)
                      .withValues(alpha: dark ? .30 : .20),
                  blurRadius: 12,
                  spreadRadius: -2,
                  offset: const Offset(0, 3),
                ),
              ]
            : const [],
      ),
      child: Icon(
        icon,
        size: 23,
        color: selected ? Colors.white : colors.onSurfaceVariant,
      ),
    );
  }
}
