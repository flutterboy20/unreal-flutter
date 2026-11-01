import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// A sheet hinged on its left edge (the spine) that turns over to lie on the
/// other side of the spine: the book's cover, or a page being turned.
///
/// [back] is built as it should look once it lies on the left, so it reads
/// correctly when the turn mirrors it.
class Leaf extends StatelessWidget {
  const Leaf({
    super.key,
    required this.turn,
    required this.front,
    required this.back,
    required this.radius,
    this.depth = 0.0011,
    this.twist = 0,
  });

  /// 0 flat on the right of the spine, 1 flat on the left.
  final double turn;
  final Widget front;
  final Widget back;

  /// Shape of [front], used for the shading that darkens the leaf mid-turn.
  final BorderRadius radius;

  /// Perspective strength; lower keeps a thin page from ballooning at the viewer.
  final double depth;

  /// Lean of the free edge mid-turn, so a corner leads like a hand lifting it.
  final double twist;

  @override
  Widget build(BuildContext context) {
    final showBack = turn > 0.5;
    final arc = math.sin(math.pi * turn);
    final shade = arc * 0.2;
    final face = showBack
        ? Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(-1, 1, 1),
            child: back,
          )
        : front;

    return Transform(
      alignment: Alignment.centerLeft,
      transform: Matrix4.identity()
        ..setEntry(3, 2, depth)
        ..rotateY(math.pi * turn)
        ..rotateX(twist * arc),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          color: Color.fromRGBO(0, 0, 0, shade),
        ),
        child: face,
      ),
    );
  }
}
