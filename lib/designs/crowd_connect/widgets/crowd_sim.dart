import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/animation.dart';
import 'package:qr/qr.dart';

import '../motion.dart';
import '../theme.dart';

/// Plain-Dart simulation behind the crowd. One particle per dark QR module.
///
/// The crowd lives on a hyperboloid (an hourglass-shaped cylinder) spinning
/// around its vertical axis, seen in perspective: avatars on the far side are
/// smaller and paler. Morphing to the code, the hourglass straightens into a
/// plain cylinder, every particle spirals around the axis to its module on a
/// QR code wrapped around that cylinder, the code spins to face front, and
/// finally the cylinder unrolls flat.
///
/// The first [avatarCount] particles are visible avatars; the rest hide inside
/// an avatar and split out of it as the crowd melts into dots.
class CrowdSim {
  CrowdSim({String data = 'https://flutter.dev', int seed = 11}) {
    final qr = QrImage(
      QrCode(
        payload: QrPayload.fromString(data),
        errorCorrectLevel: QrErrorCorrectLevel.low,
        minTypeNumber: 2,
      ),
    );
    modules = qr.moduleCount;
    final cells = <(int, int)>[
      for (var r = 0; r < modules; r++)
        for (var c = 0; c < modules; c++)
          if (qr.isDark(r, c)) (c, r),
    ];
    final rnd = math.Random(seed);
    cells.shuffle(rnd);
    count = cells.length;
    avatarCount = math.min(_avatars, count);

    col = Int16List(count);
    row = Int16List(count);
    finder = List.filled(count, false);
    delay = Float32List(count);
    enter = Float32List(count);
    height = Float32List(count);
    angle = Float32List(count);
    phase = Float32List(count);
    peep = Int16List(count);
    parent = Int16List(count);
    disk = List.filled(count, CrowdConnectColors.diskDeep);
    dot = List.filled(count, CrowdConnectColors.dots.first);

    // Spread avatars evenly over the surface: wider rings get more people.
    final heights = _surfaceHeights(avatarCount, rnd);
    final mid = (modules - 1) / 2;
    for (var i = 0; i < count; i++) {
      final (c, r) = cells[i];
      col[i] = c;
      row[i] = r;
      final f = (c < 7 && r < 7) || (c >= modules - 7 && r < 7) || (c < 7 && r >= modules - 7);
      finder[i] = f;
      final dist = math.sqrt(math.pow(c - mid, 2) + math.pow(r - mid, 2)) / (mid * 1.42);
      delay[i] = f ? 1 : (dist * 0.8 + rnd.nextDouble() * 0.2).clamp(0, 0.95);
      phase[i] = rnd.nextDouble() * math.pi * 2;
      peep[i] = rnd.nextInt(peepCount);
      disk[i] = Color.lerp(CrowdConnectColors.diskPale, CrowdConnectColors.diskDeep, rnd.nextDouble())!;
      final d = CrowdConnectColors.dots[rnd.nextInt(CrowdConnectColors.dots.length)];
      dot[i] = Color.lerp(d, const Color(0xFFFFFFFF), rnd.nextDouble() * 0.18)!;
      if (i < avatarCount) {
        parent[i] = -1;
        height[i] = heights[i];
        angle[i] = i * 2.399963 + rnd.nextDouble() * 0.25;
        enter[i] = (height[i] + 1) / 2 * 0.7 + rnd.nextDouble() * 0.25;
      } else {
        final p = rnd.nextInt(avatarCount);
        parent[i] = p;
        height[i] = (height[p] + (rnd.nextDouble() - 0.5) * 0.09).clamp(-1, 1);
        angle[i] = angle[p] + (rnd.nextDouble() - 0.5) * 0.32;
        enter[i] = enter[p];
      }
    }

    x = Float32List(count);
    y = Float32List(count);
    z = Float32List(count);
    radius = Float32List(count);
    alpha = Float32List(count);
    face = Float32List(count);
    blue = Float32List(count);
    ghostX = Float32List(count);
    ghostY = Float32List(count);
    ghost = Float32List(count);
    highlight = Float32List(count);
    facing = Float32List(count);
    order = List.generate(count, (i) => i);
  }

  static const peepCount = 24;
  static const _avatars = 150;

  /// Camera distance, logical px.
  static const _camera = 900.0;

  /// Waist sharpness of the hourglass: radius = waist · √(1 + (h / c)²).
  static const _neck = 0.42;

  /// Radius of the straight cylinder the code wraps around.
  static const _wrap = 122.0;

  /// The code makes this many turns around the cylinder as it forms.
  static const _turns = 1.0;

  /// Axis tilt toward the viewer (x) and in the screen plane (z), radians.
  static const _tiltX = -0.2;
  static const _tiltZ = -0.1;

  late final int modules;
  late final int count;
  late final int avatarCount;

  // Fixed per-particle data. [height] is −1 (top) … 1 (bottom).
  late final Int16List col, row, peep, parent;
  late final List<bool> finder;
  late final Float32List delay, enter, height, angle, phase;
  late final List<Color> disk, dot;

  // Per-frame output read by the painter, in screen px. [facing] is
  // 1 toward the viewer, −1 on the far side.
  late final Float32List x, y, z, radius, alpha, face, blue, ghostX, ghostY, ghost, highlight, facing;

  /// Back to front.
  late final List<int> order;

  /// Index of the avatar currently popped forward, or -1.
  int pop = -1;
  double popAmount = 0;

  /// Cylinder rotation when the pop began. The popped avatar mostly holds
  /// this angle, so it doesn't slide sideways while it's big.
  double popSpin = 0;

  /// Lays out every particle for time [t] (s), cylinder rotation [spin] (rad),
  /// morph progress [m] (0 crowd, 1 code), finder [pulse] (0..1), shimmer
  /// clock [shine] (s, <0 = off) and [intro] seconds since the avatars loaded
  /// (<0 = hidden).
  void update({
    required Size size,
    required double t,
    required double spin,
    required double m,
    double pulse = 0,
    double shine = -1,
    double intro = 99,
    bool still = false,
  }) {
    final w = size.width, h = size.height;
    final jitter = still ? 0.0 : 1.0;

    final eA = CrowdConnectMotion.squeeze.transform(_iv(m, 0, 0.38));
    final faceOut = 1 - Curves.easeOut.transform(_iv(m, 0.04, 0.28));
    final toBlue = _iv(m, 0.1, 0.4);
    final shrink = CrowdConnectMotion.squeeze.transform(_iv(m, 0.12, 0.5));
    final solid = _iv(m, 0.1, 0.42);
    final split = _iv(m, 0.14, 0.38);

    // Code on the cylinder: spins to face front, then unrolls flat.
    final theta = -_turns * 2 * math.pi * (1 - Curves.easeInOutCubic.transform(_iv(m, 0.3, 0.84)));
    final flat = Curves.easeInOutCubic.transform(_iv(m, 0.8, 1.0));
    final k = (1 - flat) / _wrap;
    final frontScale = _camera / (_camera - _wrap);
    final pitch = CrowdConnectSpace.qrSize / modules / frontScale;
    final mid = (modules - 1) / 2;

    final cx = w / 2;
    final cy = h * _lerp(0.47, 0.5, eA);
    final waistR = w * 0.17;
    final halfH = _lerp(h * 0.5, pitch * modules * 0.62, eA);
    final tiltX = _tiltX * (1 - eA), tiltZ = _tiltZ * (1 - eA);
    final cX = math.cos(tiltX), sX = math.sin(tiltX);
    final cZ = math.cos(tiltZ), sZ = math.sin(tiltZ);
    final dotR = CrowdConnectSpace.dotRadius / frontScale;

    for (var i = 0; i < count; i++) {
      final a = parent[i] < 0 ? i : parent[i];
      final hn = height[i];

      // Crowd: on the hourglass, straightening into a cylinder.
      final hourglass = waistR * math.sqrt(1 + (hn / _neck) * (hn / _neck));
      final rc = _lerp(hourglass, _wrap, eA);
      final yc = hn * halfH + jitter * 2.2 * math.sin(t * 1.3 + phase[a]) * (1 - eA);
      final popped = a == pop && popAmount > 0;
      final pc = angle[i] + (popped ? _lerp(spin, popSpin + (spin - popSpin) * 0.15, popAmount) : spin);

      // Code: module position on the (un)rolling cylinder, in axis coords.
      final u = (col[i] - mid) * pitch, v = (row[i] - mid) * pitch;
      double tx, tz;
      if (k > 1e-5) {
        tx = math.sin(k * u + theta) / k;
        tz = _wrap - (1 - math.cos(k * u + theta)) / k;
      } else {
        tx = u;
        tz = _wrap;
      }
      final pt = math.atan2(tx, tz);
      final rt = math.sqrt(tx * tx + tz * tz);

      // Spiral around the axis from crowd to code, staggered per particle.
      final start = 0.3 + 0.3 * delay[i];
      final raw = _iv(m, start, start + 0.3);
      final eB = Curves.easeInOutCubic.transform(raw);
      final eR = CrowdConnectMotion.land.transform(raw);
      var dp = (pt - pc) % (2 * math.pi);
      if (dp > math.pi) dp -= 2 * math.pi;
      final p = pc + dp * eB;
      final r = _lerp(rc, rt, eR);
      final y3 = _lerp(yc, v, eB);

      // To 3D, tilt the axis, project.
      final x3 = r * math.sin(p);
      final z3 = r * math.cos(p);
      final yt = y3 * cX - z3 * sX;
      final zt = y3 * sX + z3 * cX;
      final s = _camera / (_camera - zt);
      final px = x3 * s, py = yt * s;
      final sx = cx + px * cZ - py * sZ;
      final sy = cy + px * sZ + py * cZ;

      final fc = math.cos(p);
      final depth = (fc + 1) / 2;

      // Size: avatar disc → dot, scaled by perspective.
      var d = CrowdConnectSpace.avatar;
      final inRaw = intro < 0 ? 0.0 : _iv(intro, enter[a], enter[a] + 0.55);
      d *= math.max(0, Curves.easeOutBack.transform(inRaw));
      var crowdAlpha = _lerp(0.3, 1, depth * depth) * math.min(1, inRaw * 2);
      if (a == pop && popAmount > 0) {
        d *= 1 + (CrowdConnectMotion.popScale - 1) * popAmount;
        crowdAlpha = _lerp(crowdAlpha, 1, popAmount);
      }
      var rad = _lerp(d / 2, dotR, shrink) * s;
      if (finder[i] && pulse > 0) rad *= 1 + 0.38 * math.sin(math.pi * pulse);

      var hl = 0.0;
      if (shine >= 0) {
        final sh = (col[i] + row[i]) / (2 * modules);
        final wave = (shine % CrowdConnectMotion.shimmerEvery) / 1.6 - 0.25;
        final e = (sh - wave) / 0.09;
        hl = math.exp(-e * e);
        rad += hl * 0.7;
      }

      // Fade out under the button; far side of the code stays dim until it unrolls.
      final bottomFade = 1 - _smooth(h * 0.72, h * 0.88, sy) * (1 - eA);
      final dotAlpha = _lerp(_lerp(0.12, 1, depth * depth), 1, flat);
      final al = parent[i] >= 0 ? split * dotAlpha : _lerp(crowdAlpha, dotAlpha, solid);

      final vx = x[i] - sx, vy = y[i] - sy;
      x[i] = sx;
      y[i] = sy;
      // The popped avatar rises through the layers as it grows.
      z[i] = popped ? zt + popAmount * 600 : zt;
      facing[i] = fc;
      radius[i] = rad;
      alpha[i] = al * bottomFade;
      face[i] = parent[i] >= 0 ? 0 : faceOut;
      blue[i] = toBlue;
      highlight[i] = hl;

      // Motion trail from last frame's position while particles fly.
      final speed = math.sqrt(vx * vx + vy * vy);
      if (m > 0 && m < 1 && speed > 2 && speed < 120) {
        ghostX[i] = sx + vx * 2.2;
        ghostY[i] = sy + vy * 2.2;
        ghost[i] = (speed / 30).clamp(0.0, 0.35);
      } else {
        ghost[i] = 0;
      }
    }

    order.sort((p, q) => z[p].compareTo(z[q]));
  }

  /// Heights in −1..1 spaced so each avatar gets equal surface area.
  static List<double> _surfaceHeights(int n, math.Random rnd) {
    const steps = 400;
    final cdf = Float64List(steps + 1);
    for (var j = 1; j <= steps; j++) {
      final hn = -1 + 2 * (j - 0.5) / steps;
      cdf[j] = cdf[j - 1] + math.sqrt(1 + (hn / _neck) * (hn / _neck));
    }
    final total = cdf[steps];
    final out = <double>[];
    var j = 0;
    for (var i = 0; i < n; i++) {
      final target = (i + 0.2 + rnd.nextDouble() * 0.6) / n * total;
      while (j < steps - 1 && cdf[j + 1] < target) {
        j++;
      }
      final f = ((target - cdf[j]) / (cdf[j + 1] - cdf[j])).clamp(0.0, 1.0);
      out.add(-1 + 2 * (j + f) / steps);
    }
    return out;
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
  static double _iv(double v, double a, double b) => ((v - a) / (b - a)).clamp(0.0, 1.0);
  static double _smooth(double a, double b, double v) {
    final t = _iv(v, a, b);
    return t * t * (3 - 2 * t);
  }
}
