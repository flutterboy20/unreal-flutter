import 'package:flutter/material.dart';

import '../model/file_scene.dart';
import '../model/layout.dart';
import '../theme.dart';

/// Lies exactly over the lines of the new note. Empty, it shows a reply that
/// "send" will write for you.
class NoteField extends StatelessWidget {
  const NoteField(this.scene, {super.key, required this.controller, required this.onSend});

  final FileScene scene;
  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final layout = scene.layout, s = layout.scale;
    final style = ContactFilesText.note.copyWith(fontSize: ContactFilesText.note.fontSize! * s, letterSpacing: 0.1 * s);
    const pad = FileLayout.notePadding;
    return AnimatedBuilder(
      animation: scene,
      builder: (context, field) {
        final contact = scene.active?.contact;
        if (contact == null || !scene.composing.value || scene.sending != null) return const SizedBox.shrink();
        final note = scene.noteRect;
        final away = (1 - scene.compose.x) * (layout.height - layout.noteTop + 40);
        return Positioned(
          left: (note.left + pad) * s,
          top: (note.top + pad + away) * s,
          width: (note.width - pad * 2) * s,
          height: 31 * 6 * s,
          child: TextField(
            controller: controller,
            onSubmitted: (_) => onSend(),
            style: style.copyWith(color: contact.colors.ink),
            cursorColor: contact.colors.tab,
            cursorHeight: 22 * s,
            maxLines: 6,
            maxLength: 150,
            textInputAction: TextInputAction.send,
            textCapitalization: TextCapitalization.none,
            strutStyle: StrutStyle.disabled,
            decoration: InputDecoration.collapsed(
              hintText: contact.reply,
              hintStyle: style.copyWith(color: contact.colors.ink.withValues(alpha: 0.26)),
              hintMaxLines: 6,
            ).copyWith(counterText: ''),
          ),
        );
      },
    );
  }
}
