import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../model/contacts.dart';
import '../model/file_scene.dart';
import '../model/layout.dart';
import '../model/sheets.dart';
import '../motion.dart';
import '../theme.dart';
import 'envelope_art.dart';
import 'folder_art.dart';
import 'lettering.dart';
import 'photo_art.dart';

/// The drawer, the folder that was taken out, and everything in it.
class FilePainter extends CustomPainter {
  FilePainter(this.scene, this.text)
    : _photos = PhotoArt(scene.photos, text),
      _notes = NoteArt(text),
      super(repaint: scene);

  final FileScene scene;
  final Lettering text;
  final PhotoArt _photos;
  final NoteArt _notes;
  late final _envelopes = EnvelopeArt(_photos, text);

  FileLayout get _layout => scene.layout;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..scale(_layout.scale);
    for (var i = 0; i < contacts.length; i++) {
      _folder(canvas, i);
    }
    final file = scene.active;
    if (file == null) return;
    _dim(canvas, file);
    _inHand(canvas, file);
    if (scene.compose.x > 0) _composing(canvas, file);
  }

  void _folder(Canvas canvas, int i) {
    final contact = contacts[i], file = scene.active, taken = file?.index == i;
    final y = scene.folderY(i);
    final seen = y < _layout.height + 20 && y > -230;
    if (contact.isFirst && seen) {
      _at(canvas, y - scene.cardGap(y), () => FolderArt.card(canvas, contact, text));
    }
    if (!taken) {
      if (!seen) return;
      _at(canvas, y, () => FolderArt.back(canvas, contact, text));
      _at(canvas, y + FileLayout.pocketFiled, () => FolderArt.pocket(canvas, contact));
      return;
    }
    final up = scene.activeY, scale = 1 - scene.sunk.x * (1 - FileLayout.sunkScale);
    _at(canvas, up, () => FolderArt.back(canvas, contact, text), scale);
    _contents(canvas, file!);
    _at(canvas, up + scene.pocket.x * scale, () => FolderArt.pocket(canvas, contact), scale);
  }

  void _at(Canvas canvas, double y, VoidCallback paint, [double scale = 1]) {
    canvas
      ..save()
      ..translate(FileLayout.width / 2 * (1 - scale), y)
      ..scale(scale);
    paint();
    canvas.restore();
  }

  /// Letters and polaroids that aren't in anyone's hand, back to front.
  void _contents(Canvas canvas, ContactFile file) {
    if (scene.phase.value == FilePhase.drawer && scene.peek.x == 0 && file.envelopes.every((e) => e.out.x == 0)) return;
    for (final e in file.envelopes.reversed) {
      if (!_held(file, e)) _face(canvas, file, e);
    }
    for (final (i, p) in file.polaroids.indexed.toList().reversed) {
      if (p.out.x > 0 && p.hold.x <= 0.02) _polaroid(canvas, file, p, i);
    }
  }

  /// In someone's hand, above everything else. One from further back in the pile
  /// gets there while it is seen edge-on, so it never jumps through the others.
  static bool _held(ContactFile file, EnvelopeState e) =>
      _turned(e) >= math.pi / 2 || (e == file.envelopes.first && (e.read > 0 || e.stamp < 1));

  static double _turned(EnvelopeState e) => math.pi * ContactFilesMotion.readFlip.transform(e.read.clamp(0, 1));

  void _face(Canvas canvas, ContactFile file, EnvelopeState e) {
    final pose = _layout.envelopePose(e, scene.activeY, scene.peek.x);
    final first = e == file.envelopes.first;
    final bounce = first ? 1 + scene.thump.x * 0.7 : 1.0;
    onSheet(canvas, (x: pose.x, y: pose.y, angle: pose.angle, scale: pose.scale * bounce), () {
      EnvelopeArt.turn(canvas, _turned(e));
      sheetShadow(canvas, EnvelopeArt.sheet, pose.angle, 5 + 11 * e.out.x.clamp(0, 1), first ? 1 : 0.72);
      final name = file.contact.name;
      _envelopes.front(canvas, e.paper, e.letter.mine ? 'to $name' : name, e.letter.subject, e.letter.stamp, e.stamp);
    });
  }

  void _polaroid(Canvas canvas, ContactFile file, PolaroidState p, int i) {
    final pose = _layout.polaroidPose(p, i, scene.activeY);
    onSheet(canvas, pose, () {
      _photos.paintPolaroid(canvas, p.photo, p.caption, file.contact.colors.ink, pose.angle, p.hold.x.clamp(0, 1));
    });
  }

  /// Washes everything else in the color of the room, so it stays bright.
  void _dim(Canvas canvas, ContactFile file) {
    final dim = scene.dim.x.clamp(0.0, 1.0);
    if (dim <= 0) return;
    canvas.drawRect(
      Offset.zero & Size(FileLayout.width, _layout.height),
      Paint()..color = file.contact.colors.flood.withValues(alpha: 0.78 * dim),
    );
  }

  /// The envelope being opened, and the polaroid being looked at.
  void _inHand(Canvas canvas, ContactFile file) {
    for (final e in file.envelopes) {
      if (_held(file, e)) _turned(e) < math.pi / 2 ? _face(canvas, file, e) : _opened(canvas, file, e);
    }
    for (final (i, p) in file.polaroids.indexed.toList().reversed) {
      if (p.hold.x > 0.02) _polaroid(canvas, file, p, i);
    }
  }

  void _opened(Canvas canvas, ContactFile file, EnvelopeState e) {
    final colors = file.contact.colors, t = e.read;
    final pose = _layout.envelopePose(e, scene.activeY, scene.peek.x);
    final note = _layout.notePose(e, pose);
    final open = ContactFilesMotion.readFlap.transform(t), clear = t >= ContactFilesMotion.readClear;
    final turn = _turned(e) - math.pi;

    void letter(double shadow) {
      canvas
        ..save()
        ..translate(note.x, note.top)
        ..scale(note.scale);
      _notes.paint(
        canvas,
        colors,
        fold: note.fold,
        body: e.letter.body,
        sign: '- ${e.letter.mine ? 'me' : file.contact.name.split(' ').first.toLowerCase()}',
        ink: e.ink,
        shadow: shadow,
      );
      canvas.restore();
    }

    _envelope(canvas, pose, turn, e.paper, colors, open, open > 0.5 && !clear ? () => letter(0) : null);
    if (clear) {
      letter(((t - ContactFilesMotion.readClear) / 0.12).clamp(0, 1));
    }
  }

  /// The back of an envelope, with [inside] half way out of it.
  void _envelope(
    Canvas canvas,
    Pose pose,
    double turn,
    Color paper,
    SectionColors colors,
    double open,
    VoidCallback? inside,
  ) {
    onSheet(canvas, pose, () {
      EnvelopeArt.turn(canvas, turn);
      sheetShadow(canvas, EnvelopeArt.sheet, pose.angle, 16);
      _envelopes.behindNote(canvas, colors, open);
    });
    inside?.call();
    onSheet(canvas, pose, () {
      EnvelopeArt.turn(canvas, turn);
      _envelopes.beforeNote(canvas, paper, colors, open);
    });
  }

  /// A new note, with its envelope waiting underneath.
  void _composing(Canvas canvas, ContactFile file) {
    final away = 1 - scene.compose.x, colors = file.contact.colors;
    final envelope = (
      x: FileLayout.width / 2,
      y: _layout.envelopeAside + away * (_layout.height - _layout.envelopeAside + 140),
      angle: -0.035,
      scale: 0.94,
    );
    _envelope(canvas, envelope, 0, scene.newPaper, colors, 1, null);
    canvas
      ..save()
      ..translate(FileLayout.width / 2, _layout.noteTop + away * (_layout.height - _layout.noteTop + 40))
      ..rotate(away * 0.12);
    final text = scene.sending;
    _notes.paint(canvas, colors, fold: 1, body: text ?? '', sign: text == null ? '' : '- me', ink: scene.sendInk, guide: true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(FilePainter old) => old.scene != scene || old.text != text;
}
