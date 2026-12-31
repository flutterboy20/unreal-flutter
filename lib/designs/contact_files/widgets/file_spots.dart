import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../model/contacts.dart';
import '../model/file_scene.dart';
import '../model/layout.dart';
import '../showcase.dart';

/// Tells screen readers, and the showcase, where things are. Everything on the
/// stage is painted, so these invisible boxes stand in for it. Touches go
/// through them to the stage itself.
class FileSpots extends StatelessWidget {
  const FileSpots(this.scene, {super.key});

  final FileScene scene;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ValueListenableBuilder(
        valueListenable: scene.phase,
        builder: (context, phase, _) => switch (phase) {
          FilePhase.drawer => Semantics(container: true, label: 'Contact files', child: _drawer()),
          FilePhase.folder => _spots([
            (
              ContactFilesKeys.pocket,
              Rect.fromLTWH(20, scene.layout.openY, 357, FileLayout.pocketOpen + FileLayout.pocketHeight),
              'Letters from ${scene.active!.contact.name}',
              scene.spread,
            ),
          ]),
          FilePhase.letters => _spots([
            (ContactFilesKeys.envelope, _around(scene.layout.fanned(0), FileLayout.envelope), 'Top letter', null),
            (ContactFilesKeys.polaroid, _around(scene.layout.polaroidLaid(0), FileLayout.polaroid), 'Photo', null),
            (
              ContactFilesKeys.sunk,
              Rect.fromLTWH(28, scene.layout.sunkY, 335, scene.layout.height - scene.layout.sunkY),
              'Put the letters back',
              scene.putBack,
            ),
          ]),
        },
      ),
    );
  }

  static Rect _around(Pose p, Size size) =>
      Rect.fromCenter(center: Offset(p.x, p.y), width: size.width, height: size.height);

  Widget _drawer() {
    final s = scene.layout.scale;
    return Flow(
      delegate: _DrawerFlow(scene),
      children: [
        for (var i = 0; i < contacts.length; i++)
          SizedBox(
            key: ContactFilesKeys.folder(i),
            width: 357 * s,
            height: FileLayout.pitch * s,
            child: Semantics(button: true, label: contacts[i].name, onTap: () => scene.open(i)),
          ),
      ],
    );
  }

  Widget _spots(List<(Key, Rect, String, VoidCallback?)> spots) {
    final s = scene.layout.scale;
    return Stack(
      children: [
        for (final (key, rect, label, onTap) in spots)
          Positioned(
            key: key,
            left: rect.left * s,
            top: rect.top * s,
            width: rect.width * s,
            height: rect.height * s,
            child: Semantics(button: onTap != null, label: label, onTap: onTap, child: const SizedBox.expand()),
          ),
      ],
    );
  }
}

class _DrawerFlow extends FlowDelegate {
  _DrawerFlow(this.scene) : super(repaint: scene);

  final FileScene scene;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) => constraints.loosen();

  @override
  void paintChildren(FlowPaintingContext context) {
    final s = scene.layout.scale;
    for (var i = 0; i < context.childCount; i++) {
      final y = scene.folderY(i);
      if (y > scene.layout.height || y < -FileLayout.pitch) continue;
      context.paintChild(i, transform: Matrix4.translationValues(18 * s, math.max(y, -40) * s, 0));
    }
  }

  @override
  bool shouldRepaint(_DrawerFlow old) => old.scene != scene;
}
