import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';

/// Shows a newly read page of a list from its top, not from where the pager
/// stood. [top] is the key of what the list begins under.
Future<void> showListTop(GlobalKey top) async {
  final context = top.currentContext;
  if (context == null || !context.mounted) return;
  await Scrollable.ensureVisible(
    context,
    duration: const Duration(milliseconds: 200),
    alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
  );
}

/// Moves between the numbered pages of a list the server keeps: in the
/// middle of the line, the page on screen out of how many there are, between
/// the steps to its neighbours. A list of a single page only says how much
/// it holds. The list itself reads only the page it shows.
class Pager extends StatelessWidget {
  const Pager({
    super.key,
    required this.id,
    required this.page,
    required this.pages,
    required this.onPage,
    this.total,
    this.loading = false,
  });

  /// Starts the keys of the buttons, so the pagers of two lists stay apart.
  final String id;

  /// The page on screen, from 1.
  final int page;
  final int pages;

  /// How many rows all pages hold together, when the list says so: told
  /// only where there is a single page.
  final int? total;

  /// A page is on its way: the buttons wait for it.
  final bool loading;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // A window over the page is small enough to need no line above.
    final line = ModalRoute.of(context) is PopupRoute
        ? null
        : BoxDecoration(
            border: Border(top: BorderSide(color: colors.outlineVariant)),
          );

    if (pages <= 1) {
      return Container(
        key: ValueKey('$id-pager'),
        decoration: total == null ? null : line,
        constraints: BoxConstraints(minHeight: total == null ? 0 : 44),
        alignment: Alignment.center,
        child: total == null
            ? null
            : Text(
                s.pagerTotal(total!),
                key: ValueKey('$id-pager-total'),
                textAlign: TextAlign.center,
                style: muted,
              ),
      );
    }

    final first = page <= 1;
    final last = page >= pages;
    Widget step(String part, IconData icon, String tooltip, int? target) =>
        IconButton(
          key: ValueKey('$id-pager-$part'),
          tooltip: tooltip,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          // Nothing lies before the first page or after the last one.
          onPressed: loading || target == null ? null : () => onPage(target),
          icon: Icon(icon, size: 22),
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        // The jumps to both ends are there where the line has room.
        final ends = pages > 2 && constraints.maxWidth >= 480;
        return Container(
          key: ValueKey('$id-pager'),
          decoration: line,
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (ends)
                step(
                  'first',
                  Icons.first_page_rounded,
                  s.pagerFirst,
                  first ? null : 1,
                ),
              step(
                'prev',
                Icons.chevron_left_rounded,
                s.pagerPrevious,
                first ? null : page - 1,
              ),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 64),
                  child: Semantics(
                    liveRegion: true,
                    child: loading
                        ? Center(
                            widthFactor: 1,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(child: _label(s, theme)),
                                const SizedBox(width: 8),
                                SizedBox.square(
                                  key: ValueKey('$id-pager-loading'),
                                  dimension: 14,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : _label(s, theme),
                  ),
                ),
              ),
              step(
                'next',
                Icons.chevron_right_rounded,
                s.pagerNext,
                last ? null : page + 1,
              ),
              if (ends)
                step(
                  'last',
                  Icons.last_page_rounded,
                  s.pagerLast,
                  last ? null : pages,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _label(S s, ThemeData theme) => Text(
    s.pagerPage(page, pages),
    key: ValueKey('$id-pager-label'),
    textAlign: TextAlign.center,
    maxLines: 1,
    softWrap: false,
    style: theme.textTheme.labelLarge?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}
