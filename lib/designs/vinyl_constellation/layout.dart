import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/animation.dart';

import 'motion.dart';
import 'theme.dart';
import 'tracks.dart';

enum DiscRole { coin, center, satellite, far, trail }

/// Everything needed to paint one cover disc for one frame, in screen space.
class DiscSpec {
  const DiscSpec({
    required this.track,
    required this.center,
    required this.width,
    this.squash = 1,
    this.band = 0,
    this.sheen = 0,
    this.opacity = 1,
    this.blur = 0,
    this.ring = 0,
    this.z = 0,
    this.role = DiscRole.coin,
    this.slot = -1,
  });

  final int track;
  final Offset center;
  final double width;

  /// Height ÷ width of the face ellipse: 1 faces the viewer, ~0.3 is edge-on.
  final double squash;

  /// Coin edge thickness in px. Positive shows below the face, negative above.
  final double band;

  /// Where the specular streak sits, -1..1.
  final double sheen;
  final double opacity;
  final double blur;

  /// Outline ring around the centre node, 0..1.
  final double ring;
  final double z;
  final DiscRole role;

  /// Satellite slot, used for showcase keys.
  final int slot;

  DiscSpec copyWith({double? opacity, double? width, Offset? center}) => DiscSpec(
    track: track,
    center: center ?? this.center,
    width: width ?? this.width,
    squash: squash,
    band: band,
    sheen: sheen,
    opacity: opacity ?? this.opacity,
    blur: blur,
    ring: ring,
    z: z,
    role: role,
    slot: slot,
  );

  static DiscSpec lerp(DiscSpec a, DiscSpec b, double t) => DiscSpec(
    track: b.track,
    center: Offset.lerp(a.center, b.center, t)!,
    width: lerpDouble(a.width, b.width, t)!,
    squash: lerpDouble(a.squash, b.squash, t)!,
    band: lerpDouble(a.band, b.band, t)!,
    sheen: lerpDouble(a.sheen, b.sheen, t)!,
    opacity: lerpDouble(a.opacity, b.opacity, t)!,
    blur: lerpDouble(a.blur, b.blur, t)!,
    ring: lerpDouble(a.ring, b.ring, t)!,
    z: lerpDouble(a.z, b.z, t)!,
    role: t < 0.5 ? a.role : b.role,
    slot: t < 0.5 ? a.slot : b.slot,
  );
}

double _smoothstep(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// The coin column. [pos] is the scroll position in items (unbounded; the
/// queue wraps), [enter] runs 0→1 once on load.
List<DiscSpec> stackLayout(double pos, Offset anchor, double enter) {
  final out = <DiscSpec>[];
  for (var i = pos.floor() - 12; i <= pos.ceil() + 12; i++) {
    final d = i - pos;
    final ad = d.abs();
    if (ad > 12) continue;
    // 0 at focus, ~1 one coin away: drives tilt, shrink and the focus gap.
    final e = 1 - math.exp(-math.pow(1.8 * ad, 2));
    final lead = math.min(ad, 10) * 0.04;
    final unfurl = Curves.easeOutCubic.transform(
      Interval(lead, math.min(1, lead + 0.55)).transform(enter),
    );
    final y = d.sign * (62 * e + 25 * ad) * unfurl;
    final scale = 1 - 0.32 * e - 0.01 * math.max(ad - 1, 0);
    // Neighbours stay ~65° tilted so their faces overlap like stacked coins.
    final theta = (60 + 6 * math.min(ad / 6, 1)) * math.pi / 180 * e;
    out.add(DiscSpec(
      track: wrapTrack(i),
      center: anchor + Offset(0, y),
      width: VinylConstellationSpace.coin * scale * (0.55 + 0.45 * unfurl),
      squash: math.cos(theta),
      band: -d.sign * 7 * scale * math.sin(theta),
      sheen: (d / 1.5).clamp(-1.0, 1.0),
      opacity: (1 - _smoothstep(8.5, 11.5, ad)) * unfurl,
      z: -ad,
    ));
  }
  return out;
}

/// One node of the constellation in world space, animating from → to.
class _Node {
  _Node(this.track, DiscSpec spec, this.delay)
      : from = spec,
        to = spec;

  final int track;
  DiscSpec from;
  DiscSpec to;

  /// 0..1 start of this node's slice of the transition.
  double delay;
  bool popping = false;
  bool dying = false;
  double phase = 0;
}

/// Related-albums graph. Positions are in world space; [camera] is the world
/// point drawn at the screen anchor. Calling [focus] pans the camera to the
/// tapped album, leaves the old centre behind as a trail, and grows new
/// satellites out of the new centre.
class ConstellationModel {
  final _nodes = <int, _Node>{};
  final trail = <int>[];
  final satellites = <int>[];
  final far = <int, int>{}; // far track -> parent satellite
  int center = 0;
  Offset _camFrom = Offset.zero;
  Offset _camTo = Offset.zero;
  double _t = 1;
  final _rng = math.Random(7);

  static const _slots = 8;

  /// Starts the graph around [focus] using its stack neighbours, so the coins
  /// can fly straight into their spokes.
  void reset(int focus) {
    _nodes.clear();
    trail.clear();
    satellites.clear();
    far.clear();
    center = focus;
    _camFrom = _camTo = Offset.zero;
    _t = 1;
    _put(focus, _centerSpec(focus, Offset.zero), 0);
    // Slot angles at 22.5 + 45k: coins above the focus go to the top spokes.
    const order = [-1, -2, -3, -4, 1, 2, 3, 4];
    const angles = [-67.5, -112.5, -22.5, -157.5, 67.5, 112.5, 22.5, 157.5];
    for (var k = 0; k < _slots; k++) {
      final track = wrapTrack(focus + order[k]);
      final a = angles[k] * math.pi / 180;
      final r = 132.0 + (k.isOdd ? 14 : 0);
      final pos = Offset(math.cos(a), math.sin(a)) * r;
      satellites.add(track);
      _put(track, _satelliteSpec(track, pos, k), 0);
      final farTrack = wrapTrack(focus + order[k] + order[k].sign * 4);
      final fa = a + (k.isEven ? 0.2 : -0.2);
      far[farTrack] = track;
      _put(farTrack, _farSpec(farTrack, Offset(math.cos(fa), math.sin(fa)) * (r + 88)), 0);
    }
  }

  bool get busy => _t < 1;

  void focus(int track) {
    if (track == center) return;
    _capture();
    final oldCenter = center;
    final oldPos = _nodes[oldCenter]!.to.center;
    final newPos = _nodes[track]?.to.center ?? oldPos;

    final children = far.entries.where((e) => e.value == track).map((e) => e.key).toList();
    final back = trail.indexOf(track);
    if (back >= 0) {
      trail.removeRange(back, trail.length);
    } else {
      trail.add(oldCenter);
    }
    while (trail.length > 4) {
      trail.removeAt(0);
    }
    center = track;

    // Pick seven new neighbours: the tapped album's own far nodes first, so
    // they visibly move in, then fresh ones.
    final used = <int>{center, ...trail};
    final next = <int>[...children.where((c) => !used.contains(c))];
    if (back >= 0 && !used.contains(oldCenter)) next.insert(0, oldCenter);
    final pool = List<int>.generate(tracks.length, (i) => i)
      ..removeWhere((i) => used.contains(i) || next.contains(i))
      ..shuffle(_rng);
    while (next.length < _slots - 1) {
      next.add(pool.removeLast());
    }
    next.length = _slots - 1;

    final toward = trail.isEmpty ? oldPos : _nodes[trail.last]!.to.center;
    final base = trail.isEmpty && toward == newPos
        ? _rng.nextDouble() * math.pi * 2
        : math.atan2(toward.dy - newPos.dy, toward.dx - newPos.dx);

    final keep = <int>{center, ...trail, ...next};
    satellites
      ..clear()
      ..addAll(next);
    far.clear();
    for (var k = 0; k < next.length; k++) {
      final a = base + (k + 1) * 2 * math.pi / _slots + (_rng.nextDouble() - 0.5) * 0.18;
      final r = 128.0 + (k.isOdd ? 16 : 0) + _rng.nextDouble() * 8;
      final pos = newPos + Offset(math.cos(a), math.sin(a)) * r;
      _target(next[k], _satelliteSpec(next[k], pos, k), newPos, 0.22 + k * 0.035);
      if (k == 3 || pool.isEmpty) continue;
      final farTrack = pool.removeLast();
      final fa = a + (k.isEven ? 0.22 : -0.22);
      far[farTrack] = next[k];
      keep.add(farTrack);
      _target(farTrack, _farSpec(farTrack, newPos + Offset(math.cos(fa), math.sin(fa)) * (r + 86)),
          newPos, 0.4 + k * 0.035);
    }
    _target(center, _centerSpec(center, newPos), newPos, 0);
    for (var age = 1; age <= trail.length; age++) {
      final t = trail[trail.length - age];
      final n = _nodes[t];
      if (n == null) continue;
      _target(t, _trailSpec(t, n.to.center, age), newPos, 0);
    }
    for (final n in _nodes.values) {
      if (keep.contains(n.track)) continue;
      n
        ..dying = true
        ..delay = 0
        ..to = n.to.copyWith(opacity: 0, width: n.to.width * 0.5);
    }
    _camFrom = _camera(_t);
    _camTo = newPos;
    _t = 0;
  }

  /// Advances the running transition to [t] (0..1).
  void seek(double t) {
    _t = t;
    if (t >= 1) {
      _nodes.removeWhere((_, n) => n.dying);
      for (final n in _nodes.values) {
        n
          ..from = n.to
          ..popping = false;
      }
    }
  }

  Offset _camera(double t) =>
      Offset.lerp(_camFrom, _camTo, VinylConstellationMotion.travelCurve.transform(t))!;

  /// Current specs in screen space. [drift] runs 0..1 forever.
  List<DiscSpec> layout(Offset anchor, double drift) {
    final cam = _camera(_t);
    final out = <DiscSpec>[];
    for (final n in _nodes.values) {
      final s = _value(n);
      final wobble = n.track == center
          ? Offset.zero
          : Offset(
              math.sin((drift + n.phase) * 2 * math.pi),
              math.cos((drift * 2 + n.phase * 1.7) * 2 * math.pi),
            ) * 3.0;
      out.add(s.copyWith(center: anchor + s.center - cam + wobble));
    }
    return out;
  }

  DiscSpec _value(_Node n) {
    if (_t >= 1) return n.to;
    final span = n.dying ? 0.35 : (n.popping ? 0.6 : 0.8);
    final local = Interval(n.delay, math.min(1, n.delay + span)).transform(_t);
    final curve = n.popping ? VinylConstellationMotion.popCurve : VinylConstellationMotion.travelCurve;
    return DiscSpec.lerp(n.from, n.to, curve.transform(local));
  }

  void _capture() {
    for (final n in _nodes.values) {
      n
        ..from = _value(n)
        ..popping = false;
    }
    _nodes.removeWhere((_, n) => n.dying);
  }

  void _put(int track, DiscSpec spec, double delay) {
    _nodes[track] = _Node(track, spec, delay)..phase = (track * 0.137) % 1;
  }

  /// Moves an existing node to [spec], or grows a new one out of [origin].
  void _target(int track, DiscSpec spec, Offset origin, double delay) {
    final n = _nodes[track];
    if (n == null || n.dying) {
      _put(track, spec, delay);
      _nodes[track]!
        ..from = DiscSpec(
          track: track,
          center: origin,
          width: spec.width * 0.2,
          opacity: 0,
          blur: spec.blur,
          z: spec.z,
          role: spec.role,
          slot: spec.slot,
        )
        ..popping = true;
    } else {
      n
        ..to = spec
        ..delay = n.track == center ? 0 : math.min(delay, 0.12);
    }
  }

  DiscSpec _centerSpec(int track, Offset pos) => DiscSpec(
    track: track,
    center: pos,
    width: VinylConstellationSpace.center,
    ring: 1,
    z: 100,
    role: DiscRole.center,
  );

  DiscSpec _satelliteSpec(int track, Offset pos, int k) => DiscSpec(
    track: track,
    center: pos,
    width: VinylConstellationSpace.satellite + (k % 3) * 4,
    z: 80,
    role: DiscRole.satellite,
    slot: k,
  );

  DiscSpec _farSpec(int track, Offset pos) => DiscSpec(
    track: track,
    center: pos,
    width: VinylConstellationSpace.far,
    opacity: 0.38,
    blur: 3,
    z: 40,
    role: DiscRole.far,
  );

  DiscSpec _trailSpec(int track, Offset pos, int age) => DiscSpec(
    track: track,
    center: pos,
    width: VinylConstellationSpace.trail - (age - 1) * 7,
    opacity: const [1.0, 0.6, 0.32, 0.16][age - 1],
    blur: (age - 1) * 1.4,
    z: 70.0 - age,
    role: DiscRole.trail,
  );
}
