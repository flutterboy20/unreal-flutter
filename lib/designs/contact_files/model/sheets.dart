import 'dart:math' as math;
import 'dart:ui';

import '../motion.dart';
import 'contacts.dart';
import 'layout.dart';
import 'photos.dart';
import 'spring.dart';

/// One envelope on the stage.
class EnvelopeState {
  EnvelopeState(this.letter, this.paper, double place) : place = Spring(place);

  final Letter letter;
  final Color paper;

  /// 0 in the folder, 1 out on the table.
  final out = Spring();

  /// Place in the pile, 0 in front. Moves between whole numbers.
  final Spring place;

  /// How far the finger, or a flick, has carried it from its place.
  final dx = Spring();
  final dy = Spring();

  /// On its way out sideways, to go to the back of the pile. The side it left on.
  double leaving = 0;

  /// 0 closed on the pile, 1 with the note out. See [ContactFilesMotion.readMove].
  double read = 0;
  bool open = false;

  /// How much of the note has been written.
  double ink = 0;

  /// 0 without a stamp, 1 once it is stuck on. Only new letters start without.
  double stamp = 1;

  bool get busy => open || read > 0 || stamp < 1;
}

class PolaroidState {
  PolaroidState(this.photo, this.caption);

  final Photo photo;
  final String caption;
  final out = Spring();

  /// 1 while it is held up to be looked at.
  final hold = Spring();
  bool held = false;
}

/// Everything in one contact's folder. Kept after the folder is put back, so
/// letters the user has sent are still there.
class ContactFile {
  ContactFile(this.index)
    : contact = contacts[index],
      envelopes = [
        for (final (i, letter) in contacts[index].letters.indexed)
          EnvelopeState(letter, contacts[index].colors.papers[i], i.toDouble()),
      ],
      polaroids = [for (final (photo, caption) in contacts[index].photos) PolaroidState(photo, caption)];

  final int index;
  final Contact contact;

  /// Front to back.
  final List<EnvelopeState> envelopes;
  final List<PolaroidState> polaroids;

  EnvelopeState? get reading => envelopes.where((e) => e.busy).firstOrNull;
  PolaroidState? get held => polaroids.where((p) => p.held).firstOrNull;
}

/// The note while it is on its way out of an envelope.
typedef NotePose = ({double x, double top, double scale, double fold});

extension EnvelopePoses on FileLayout {
  Pose envelopePose(EnvelopeState e, double folderY, double peek) {
    final place = e.place.x;
    var pose = mixPose(filed(place, folderY, peek), fanned(place), e.out.x);
    pose = (x: pose.x + e.dx.x, y: pose.y + e.dy.x, angle: pose.angle + e.dx.x * 0.0009, scale: pose.scale);
    if (e.read <= 0) return pose;
    pose = mixPose(pose, envelopeHeld, ContactFilesMotion.readMove.transform(e.read));
    final aside = ContactFilesMotion.readDrop.transform(e.read);
    return (
      x: pose.x,
      y: mix(pose.y, envelopeAside, aside),
      angle: pose.angle - 0.035 * aside,
      scale: mix(pose.scale, 0.94, aside),
    );
  }

  NotePose notePose(EnvelopeState e, Pose envelope) {
    final inside = 0.86 * envelope.scale;
    final rise = ContactFilesMotion.readRise.transform(e.read), settle = ContactFilesMotion.readSettle.transform(e.read);
    final top = envelope.y - (FileLayout.envelope.height / 2 - 9) * envelope.scale;
    return (
      x: mix(envelope.x, FileLayout.width / 2, settle),
      top: mix(top - rise * (FileLayout.noteFold * inside + 12), noteTop, settle),
      scale: mix(inside, 1, settle),
      fold: ContactFilesMotion.readUnfold.transform(e.read),
    );
  }

  Pose polaroidPose(PolaroidState p, int i, double folderY) =>
      mixPose(mixPose(polaroidFiled(i, folderY), polaroidLaid(i), p.out.x), polaroidHeld, p.hold.x);

  double mix(double a, double b, double t) => FileLayout.mix(a, b, t);
}

/// Whether [point] is on a sheet of [size] lying at [pose].
bool hits(Pose pose, Size size, Offset point) {
  final d = point - Offset(pose.x, pose.y);
  final c = math.cos(-pose.angle), s = math.sin(-pose.angle);
  final local = Offset(d.dx * c - d.dy * s, d.dx * s + d.dy * c) / pose.scale;
  return local.dx.abs() <= size.width / 2 && local.dy.abs() <= size.height / 2;
}
