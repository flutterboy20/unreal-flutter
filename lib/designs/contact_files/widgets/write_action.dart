import 'package:flutter/widgets.dart';

import '../../../core/widgets/pressable.dart';
import '../model/file_scene.dart';
import '../model/layout.dart';
import '../showcase.dart';
import '../theme.dart';

/// "write" in the corner, which turns into "send" while a note is written.
class WriteAction extends StatelessWidget {
  const WriteAction(this.scene, {super.key, required this.onTap});

  final FileScene scene;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: scene,
      builder: (context, _) {
        final contact = scene.active?.contact;
        if (contact == null || scene.title.x <= 0) return const SizedBox.shrink();
        final send = scene.compose.x.clamp(0.0, 1.0), s = scene.layout.scale;
        final style = ContactFilesText.header.copyWith(fontSize: ContactFilesText.header.fontSize! * s);
        // Only once the color of the room has reached this corner.
        final shown = ((scene.flood.x - 0.84) * 8).clamp(0.0, 1.0);
        final busy = scene.sending != null;
        final usable = scene.phase.value == FilePhase.letters && !busy && (scene.composing.value || scene.dim.x < 0.3);

        Widget word(String text, Color color, double at) => Transform.translate(
          offset: Offset(0, 14 * (1 - at) * s),
          child: Text(text, style: style.copyWith(color: color.withValues(alpha: (at * 1.8 - 0.8).clamp(0, 1)))),
        );
        return IgnorePointer(
          ignoring: !usable,
          child: Pressable(
            key: ContactFilesKeys.action,
            haptic: false,
            onTap: onTap,
            child: ColoredBox(
              color: const Color(0x00000000),
              child: Padding(
                padding: EdgeInsets.only(top: 18 * s, right: (FileLayout.margin + 6) * s),
                child: Stack(
                  alignment: Alignment.topRight,
                  children: [
                    word('write', contact.colors.action, shown * (1 - scene.dim.x.clamp(0.0, 1.0))),
                    if (send > 0) word('send', contact.colors.action, send * (busy ? 0.75 : 1)),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
