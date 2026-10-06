import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';

/// Moves between the numbered pages of a list the server keeps: says which
/// page is on screen and how many there are, and asks for another one. The
/// list itself reads only the page it shows.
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

  /// How many rows all pages hold together, when the list says so.
  final int? total;

  /// A page is on its way: the buttons wait for it.
  final bool loading;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final first = page <= 1;
    final last = page >= pages;

    Widget step(String part, IconData icon, String tooltip, int? target) =>
        IconButton.filledTonal(
          key: ValueKey('$id-pager-$part'),
          tooltip: tooltip,
          // Nothing lies before the first page or after the last one.
          onPressed: loading || target == null ? null : () => onPage(target),
          icon: Icon(icon),
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        // The jumps to both ends need room the label would otherwise lose.
        final ends = pages > 2 && constraints.maxWidth >= 480;
        return Row(
          key: ValueKey('$id-pager'),
          children: [
            if (ends) ...[
              step(
                'first',
                Icons.first_page_rounded,
                s.pagerFirst,
                first ? null : 1,
              ),
              const SizedBox(width: 6),
            ],
            step(
              'prev',
              Icons.chevron_left_rounded,
              s.pagerPrevious,
              first ? null : page - 1,
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            s.pagerPage(page, pages),
                            key: ValueKey('$id-pager-label'),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        if (loading) ...[
                          const SizedBox(width: 8),
                          SizedBox.square(
                            key: ValueKey('$id-pager-loading'),
                            dimension: 14,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (total case final total?)
                      Text(
                        s.pagerTotal(total),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            step(
              'next',
              Icons.chevron_right_rounded,
              s.pagerNext,
              last ? null : page + 1,
            ),
            if (ends) ...[
              const SizedBox(width: 6),
              step(
                'last',
                Icons.last_page_rounded,
                s.pagerLast,
                last ? null : pages,
              ),
            ],
          ],
        );
      },
    );
  }
}
