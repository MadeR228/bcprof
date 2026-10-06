import 'package:flutter/material.dart';

import '../../models/transport_models.dart';

/// The warm amber of what was changed by hand or still waits for something.
const handChangedColor = Color(0xFFB45309);

/// The colour that stands for where a trip is.
Color tripStatusColor(DriverAssignmentStatus status) => switch (status) {
  DriverAssignmentStatus.scheduled => const Color(0xFF2563EB),
  DriverAssignmentStatus.inProgress => const Color(0xFF0F766E),
  DriverAssignmentStatus.completed => const Color(0xFF64748B),
  DriverAssignmentStatus.cancelled => const Color(0xFFB91C1C),
};

/// [color] as text and marks carry it: lighter on a dark screen.
Color statusTone(BuildContext context, Color color) =>
    Theme.of(context).brightness == Brightness.dark
    ? Color.lerp(color, Colors.white, .4)!
    : color;

/// A row of a list laid out in columns. A positive width is fixed; a
/// negative one is the share of the room that is left.
class ListColumns extends StatelessWidget {
  const ListColumns({
    super.key,
    required this.widths,
    required this.cells,
    this.gap = 16,
  });

  final List<double> widths;
  final List<Widget> cells;
  final double gap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (index, cell) in cells.indexed) ...[
        if (index > 0) SizedBox(width: gap),
        if (widths[index] > 0)
          SizedBox(width: widths[index], child: cell)
        else
          Expanded(flex: -widths[index].round(), child: cell),
      ],
    ],
  );
}

/// The room around the cells of a row of a [ListTable].
const listRowPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 12);

/// A list drawn as a table: the names of its columns, then its rows with a
/// line between them. The rows lay themselves out with [ListColumns] of the
/// same [widths].
class ListTable extends StatelessWidget {
  const ListTable({
    super.key,
    required this.widths,
    required this.labels,
    required this.rows,
  });

  final List<double> widths;
  final List<String> labels;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final line = Divider(
      height: 1,
      color: colors.outlineVariant.withValues(alpha: .6),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line,
        Container(
          color: colors.surfaceContainerLow,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: ListColumns(
            widths: widths,
            cells: [
              for (final label in labels)
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
        for (final row in rows) ...[line, row],
      ],
    );
  }
}

/// A short state in the colour that stands for it, with a mark of that
/// colour before the words; readable on a dark screen as well.
class StatePill extends StatelessWidget {
  const StatePill({
    super.key,
    required this.label,
    required this.color,
    this.dot = true,
  });

  final String label;
  final Color color;

  /// A mark of the colour before the words.
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final tone = statusTone(context, color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: tone,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
