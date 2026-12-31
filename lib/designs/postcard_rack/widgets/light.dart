import 'dart:math' as math;
import 'dart:ui';

import '../model/space.dart';

/// The sun, low and to the left of the viewer.
abstract final class Sunlight {
  static const _x = -0.42, _y = -0.34, _z = 0.84;

  static const _lit = Color(0xFFFFF6E8);
  static const _shade = Color(0xFF7C6D67);

  /// What to multiply a card's print by, given how it is turned. [indoors] is
  /// for faces that look into the rack, where little light gets.
  static Color on(CardPose pose, {required bool back, double indoors = 0}) {
    final face = back ? -1.0 : 1.0;
    final nx = math.sin(pose.yaw) * math.cos(pose.lean) * face;
    final ny = -math.sin(pose.lean) * face;
    final nz = math.cos(pose.yaw) * math.cos(pose.lean) * face;
    final facing = (nx * _x + ny * _y + nz * _z).clamp(0.0, 1.0);
    final t = (1 - (1 - facing) * (1 - facing)) * (1 - indoors);
    return Color.lerp(_shade, _lit, t)!;
  }
}
