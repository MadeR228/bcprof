import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

/// Builds its child with `visible: false` until it scrolls into view (or
/// within [margin] of it), then with `visible: true` for good.
///
/// A long page lays out all of its rows at once, so a row cannot tell from
/// being built that anybody is looking at it. This lets a row postpone work
/// that is only worth doing on screen, such as downloading a photo.
class WhenVisible extends StatefulWidget {
  const WhenVisible({super.key, required this.builder, this.margin = 250});

  final Widget Function(BuildContext context, bool visible) builder;

  /// How far outside the visible area still counts, so the work is done
  /// just before the row appears.
  final double margin;

  @override
  State<WhenVisible> createState() => _WhenVisibleState();
}

class _WhenVisibleState extends State<WhenVisible> {
  ScrollPosition? _position;
  bool _visible = false;
  bool _checkScheduled = false;
  // False on a page that is kept alive behind another tab.
  bool _pageShown = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_visible) return;
    _pageShown = Visibility.of(context);
    final position = Scrollable.maybeOf(context)?.position;
    if (!identical(position, _position)) {
      _position?.removeListener(_onScroll);
      _position = position?..addListener(_onScroll);
    }
    _checkAfterLayout();
  }

  /// A position can also move while a frame is being laid out, when nothing
  /// may be rebuilt; the check then waits for the frame to end.
  void _onScroll() {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      _checkAfterLayout();
    } else {
      _check();
    }
  }

  @override
  void didUpdateWidget(covariant WhenVisible oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Rows above may have changed height and moved this one into view.
    if (!_visible) _checkAfterLayout();
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    super.dispose();
  }

  void _checkAfterLayout() {
    if (_checkScheduled) return;
    _checkScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      if (mounted) _check();
    });
  }

  void _check() {
    if (_visible || !_pageShown) return;
    final position = _position;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (position == null || viewport == null || !position.hasPixels) {
      // Nothing scrolls here, so whatever is built is on screen.
      _show();
      return;
    }
    // The scroll offset that would put this row at the top of the viewport.
    final top = viewport.getOffsetToReveal(box, 0).offset - position.pixels;
    final extent = position.axis == Axis.vertical
        ? box.size.height
        : box.size.width;
    if (top < position.viewportDimension + widget.margin &&
        top + extent > -widget.margin) {
      _show();
    }
  }

  void _show() {
    _position?.removeListener(_onScroll);
    _position = null;
    setState(() => _visible = true);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _visible);
}
