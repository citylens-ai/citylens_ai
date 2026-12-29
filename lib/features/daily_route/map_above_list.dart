import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// The map of S-2 with the route summary under it. The map is as tall as it
/// can be while the first task stays partly visible at the bottom.
///
/// The height of [below] is known only after it is laid out (the text may
/// wrap, a notice may be there), and only then is it clear how much is left
/// for the map. A Column cannot do that, so this widget has its own small
/// layout: first [below], then the map in the space that is left.
class MapAboveList extends MultiChildRenderObjectWidget {
  MapAboveList({
    super.key,
    required this.available,
    required Widget map,
    required Widget below,
  }) : super(children: [map, below]);

  /// The height for the map and [below] together.
  final double available;

  static const double minMapHeight = 130;
  static const double maxMapHeight = 520;

  /// Not more than this part of [available]: a finger on the map moves the
  /// map, so there must be enough of the list to scroll with.
  static const double maxMapShare = 0.62;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMapAboveList(available);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderMapAboveList).available = available;
}

class _ChildData extends ContainerBoxParentData<RenderBox> {}

class _RenderMapAboveList extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ChildData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ChildData> {
  _RenderMapAboveList(this._available);

  double _available;
  set available(double value) {
    if (value == _available) return;
    _available = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ChildData) child.parentData = _ChildData();
  }

  @override
  void performLayout() {
    final map = firstChild!;
    final below = lastChild!;
    final width = constraints.maxWidth;
    below.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    final double mapHeight = max(
      MapAboveList.minMapHeight,
      [
        _available - below.size.height,
        _available * MapAboveList.maxMapShare,
        MapAboveList.maxMapHeight,
      ].reduce(min),
    );
    map.layout(BoxConstraints.tightFor(width: width, height: mapHeight));
    (below.parentData! as _ChildData).offset = Offset(0, mapHeight);
    size = Size(width, mapHeight + below.size.height);
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
