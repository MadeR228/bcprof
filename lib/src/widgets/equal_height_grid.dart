import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Sizes a small group of cards to the tallest card, without fixed heights or
/// clipped translations. Unlike intrinsic sizing, normal layout also supports
/// cards containing LayoutBuilder. All rows use the same measured height.
class EqualHeightGrid extends MultiChildRenderObjectWidget {
  const EqualHeightGrid({
    super.key,
    required this.columns,
    required this.spacing,
    required super.children,
  }) : assert(columns > 0),
       assert(spacing >= 0);

  final int columns;
  final double spacing;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEqualHeightGrid(columns, spacing, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderEqualHeightGrid).configure(
      columns,
      spacing,
      Directionality.of(context),
    );
  }
}

class _GridParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEqualHeightGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _GridParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _GridParentData> {
  _RenderEqualHeightGrid(this._columns, this._spacing, this._direction);

  int _columns;
  double _spacing;
  TextDirection _direction;

  void configure(int columns, double spacing, TextDirection direction) {
    _columns = columns;
    _spacing = spacing;
    _direction = direction;
    // Content can change while the grid configuration stays the same. The
    // previous equal-height pass gave children tight constraints, so explicitly
    // remeasure on rebuild instead of keeping their old forced height.
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _GridParentData) {
      child.parentData = _GridParentData();
    }
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final itemWidth = math.max(
      0.0,
      (width - _spacing * (_columns - 1)) / _columns,
    );
    var tallest = 0.0;
    var child = firstChild;
    while (child != null) {
      child.layout(
        BoxConstraints.tightFor(width: itemWidth),
        parentUsesSize: true,
      );
      tallest = math.max(tallest, child.size.height);
      child = (child.parentData! as _GridParentData).nextSibling;
    }
    var index = 0;
    child = firstChild;
    while (child != null) {
      child.layout(
        BoxConstraints.tightFor(width: itemWidth, height: tallest),
        parentUsesSize: true,
      );
      final data = child.parentData! as _GridParentData;
      final column = index % _columns;
      data.offset = Offset(
        (_direction == TextDirection.ltr ? column : _columns - column - 1) *
            (itemWidth + _spacing),
        (index ~/ _columns) * (tallest + _spacing),
      );
      child = data.nextSibling;
      index++;
    }
    final rows = (childCount / _columns).ceil();
    size = constraints.constrain(
      Size(width, rows * tallest + math.max(0, rows - 1) * _spacing),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
