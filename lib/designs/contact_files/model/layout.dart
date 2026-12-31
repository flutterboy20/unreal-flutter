import 'dart:math' as math;
import 'dart:ui';

import 'contacts.dart';

/// Where a loose sheet lies on the stage.
typedef Pose = ({double x, double y, double angle, double scale});

Pose mixPose(Pose a, Pose b, double t) => (
  x: a.x + (b.x - a.x) * t,
  y: a.y + (b.y - a.y) * t,
  angle: a.angle + (b.angle - a.angle) * t,
  scale: a.scale + (b.scale - a.scale) * t,
);

/// Positions measured from the reference, on a stage that is always 393 wide.
class FileLayout {
  FileLayout(Size size, {double topPadding = 0})
    : scale = size.width / width,
      height = size.height * width / size.width,
      headerTop = math.max(size.height * width / size.width * 0.087, topPadding * width / size.width + 16);

  static const width = 393.0;
  static const margin = 31.0;

  /// Distance between folders, and extra room in front of a new letter.
  static const pitch = 37.0;
  static const letterGap = 6.0;

  static const pocketHeight = 182.0;

  /// How far the front pocket starts below the name tab: filed, held up, sunk.
  static const pocketFiled = 27.0;
  static const pocketOpen = 66.0;
  static const pocketSunk = 63.0;
  static const sunkScale = 0.92;

  static const envelope = Size(295, 134);
  static const polaroid = Size(118, 141);
  static const note = Size(312, 292);
  static const noteFold = 146.0;
  static const notePadding = 24.0;

  final double scale;
  final double height;
  final double headerTop;

  late final drawerTop = height * 0.561;
  late final openY = height * 0.4155;
  late final sunkY = height - 55;
  late final noteTop = headerTop + 44;

  /// The fan sits a little lower on tall phones and higher on short ones.
  late final _shift = (height - 852) * 0.4;

  static final List<double> _offsets = () {
    var y = 0.0;
    return [
      for (var i = 0; i < contacts.length; i++) ...[
        y += i == 0 ? 0 : (contacts[i].isFirst ? pitch + letterGap : pitch),
      ],
    ];
  }();

  double folderOffset(int i) => _offsets[i];

  late final maxScroll = math.max(0.0, drawerTop + _offsets.last - (height - 58));

  // Letters, by place in the pile: 0 is in front.

  static const _fan = <Pose>[
    (x: 187, y: 320, angle: -0.190, scale: 1),
    (x: 181, y: 299, angle: -0.334, scale: 1),
    (x: 173, y: 281, angle: -0.474, scale: 1),
    (x: 166, y: 270, angle: -0.585, scale: 1),
    (x: 161, y: 263, angle: -0.670, scale: 1),
  ];

  /// In the open folder, relative to the folder.
  static const _peek = <Pose>[
    (x: 176, y: 62, angle: -0.140, scale: 0.63),
    (x: 212, y: 65, angle: -0.095, scale: 0.63),
    (x: 238, y: 68, angle: -0.060, scale: 0.63),
    (x: 238, y: 74, angle: -0.050, scale: 0.63),
    (x: 238, y: 78, angle: -0.050, scale: 0.63),
  ];

  static Pose _at(List<Pose> poses, double place) {
    final p = place.clamp(0.0, poses.length - 1.0), i = math.min(p.floor(), poses.length - 2);
    return mixPose(poses[i], poses[i + 1], p - i);
  }

  Pose fanned(double place) {
    final p = _at(_fan, place);
    return (x: p.x, y: p.y + _shift, angle: p.angle, scale: p.scale);
  }

  /// [peek] is 0 when the letter is hidden in the pocket, 1 when it shows.
  Pose filed(double place, double folderY, double peek) {
    final p = _at(_peek, place);
    return (x: p.x, y: folderY + mix(142, p.y, peek), angle: p.angle * mix(0.4, 1, peek), scale: p.scale);
  }

  static double mix(double a, double b, double t) => a + (b - a) * t;

  Pose polaroidLaid(int i) => i == 0
      ? (x: 274, y: 541 + _shift, angle: 0.236, scale: 1)
      : (x: 269, y: 512 + _shift, angle: -0.060, scale: 1);

  Pose polaroidFiled(int i, double folderY) =>
      (x: i == 0 ? 216 : 208, y: folderY + 150, angle: i == 0 ? 0.03 : -0.03, scale: 0.6);

  late final Pose polaroidHeld = (x: width / 2, y: height * 0.455, angle: -0.025, scale: 2.3);

  /// An envelope brought up to be opened, and put aside once the note is out.
  late final Pose envelopeHeld = (x: width / 2, y: height * 0.51, angle: 0, scale: 1.05);
  late final double envelopeAside = math.min(noteTop + note.height + 178, sunkY - 82);
}
