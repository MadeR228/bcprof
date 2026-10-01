import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';

/// Collapsing the options never clears the filters or the search query.
class CollapsibleFilters extends StatefulWidget {
  const CollapsibleFilters({
    super.key,
    required this.id,
    required this.activeCount,
    required this.onReset,
    required this.child,
  });

  final String id;
  final int activeCount;
  final VoidCallback onReset;
  final Widget child;

  @override
  State<CollapsibleFilters> createState() => _CollapsibleFiltersState();
}

class _CollapsibleFiltersState extends State<CollapsibleFilters> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              expanded: _expanded,
              child: OutlinedButton(
                key: ValueKey('${widget.id}-filters-toggle'),
                onPressed: () {
                  FocusScope.of(context).unfocus();
                  setState(() => _expanded = !_expanded);
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.tune_rounded, size: 18),
                    const SizedBox(width: 8),
                    Flexible(child: Text(s.filtersLabel)),
                    if (widget.activeCount > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${widget.activeCount}',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: scheme.onPrimaryContainer),
                        ),
                      ),
                    ],
                    const SizedBox(width: 4),
                    Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            if (widget.activeCount > 0)
              TextButton(
                key: ValueKey('${widget.id}-filters-reset'),
                onPressed: widget.onReset,
                child: Text(s.filtersReset),
              ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.topLeft,
          child: _expanded
              ? Padding(
                  key: ValueKey('${widget.id}-filters-options'),
                  padding: const EdgeInsets.only(top: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: widget.child,
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
