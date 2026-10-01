import 'package:flutter/material.dart';

import 'theme/theme.dart';

/// Scalable BC Profession logo drawn with Flutter primitives.
///
/// The full variant falls back to the compact mark when its parent does not
/// provide enough horizontal space.
class BcLogo extends StatelessWidget {
  const BcLogo({super.key, this.compact = false, this.size = 52})
    : assert(size > 0);

  final bool compact;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'BC Profession',
      image: true,
      child: ExcludeSemantics(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: compact
              ? _BcMark(size: size)
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final minimumFullWidth = size * 3.65;
                    final showWordmark =
                        !constraints.hasBoundedWidth ||
                        constraints.maxWidth >= minimumFullWidth;

                    if (!showWordmark) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: 1,
                        child: _BcMark(size: size),
                      );
                    }

                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _BcMark(size: size),
                        SizedBox(width: size * 0.24),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'BC Profession',
                              maxLines: 1,
                              softWrap: false,
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : Colors.black,
                                fontSize: size * 0.5,
                                fontWeight: FontWeight.w700,
                                height: 1,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _BcMark extends StatelessWidget {
  const _BcMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: BcPalette.brandPurple,
          borderRadius: BorderRadius.all(Radius.circular(size * 0.22)),
        ),
        child: Center(
          child: Text(
            'BC',
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.42,
              fontWeight: FontWeight.w800,
              height: 1,
              letterSpacing: -0.8,
            ),
          ),
        ),
      ),
    );
  }
}
