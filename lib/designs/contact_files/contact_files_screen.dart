import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'model/file_scene.dart';
import 'model/layout.dart';
import 'showcase.dart';
import 'sounds.dart';
import 'theme.dart';
import 'widgets/file_painter.dart';
import 'widgets/file_spots.dart';
import 'widgets/lettering.dart';
import 'widgets/note_field.dart';
import 'widgets/room.dart';
import 'widgets/write_action.dart';

/// A drawer of contacts, each with a folder of letters and photos. Pull one
/// out, spread the letters, read them, and write one back.
class ContactFilesScreen extends StatefulWidget {
  const ContactFilesScreen({super.key});

  @override
  State<ContactFilesScreen> createState() => _ContactFilesScreenState();
}

class _ContactFilesScreenState extends State<ContactFilesScreen> with SingleTickerProviderStateMixin {
  final _sounds = ContactFilesSounds();
  final _text = Lettering();
  final _note = TextEditingController();
  FileScene? _built;
  FileScene get _scene => _built!;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_built != null) return;
    _built = FileScene(this, sounds: _sounds, reduceMotion: MediaQuery.disableAnimationsOf(context));
    _scene.composing.addListener(_composingChanged);
    unawaited(_sounds.load());
    unawaited(_open());
  }

  Future<void> _open() async {
    await _scene.prepare();
    if (!mounted) return;
    setState(() => _ready = true);
    _scene.enter();
  }

  void _composingChanged() {
    if (_scene.composing.value) {
      _note.clear();
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  void _act() {
    if (!_scene.composing.value) return _scene.startLetter();
    FocusManager.instance.primaryFocus?.unfocus();
    _scene.send(_note.text);
  }

  @override
  void dispose() {
    _scene.dispose();
    _sounds.dispose();
    _text.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = _scene.layout = FileLayout(
      MediaQuery.sizeOf(context),
      topPadding: MediaQuery.viewPaddingOf(context).top,
    );
    final s = layout.scale, action = _scene.actionRect;

    return ValueListenableBuilder(
      valueListenable: _scene.darkRoom,
      builder: (context, dark, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: child!,
      ),
      child: ValueListenableBuilder(
        valueListenable: _scene.phase,
        builder: (context, phase, child) => PopScope(
          canPop: phase == FilePhase.drawer,
          onPopInvokedWithResult: (popped, _) => popped ? null : _scene.back(),
          child: child!,
        ),
        child: Scaffold(
          backgroundColor: ContactFilesColors.home,
          resizeToAvoidBottomInset: false,
          body: !_ready
              ? const SizedBox.expand()
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(child: CustomPaint(painter: RoomPainter(_scene, _text))),
                    Listener(
                      key: ContactFilesKeys.stage,
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (e) => _scene.down(e, e.localPosition / s),
                      onPointerMove: (e) => _scene.move(e, e.localPosition / s),
                      onPointerUp: _scene.up,
                      onPointerCancel: (e) => _scene.up(e, cancelled: true),
                      child: RepaintBoundary(child: CustomPaint(painter: FilePainter(_scene, _text))),
                    ),
                    FileSpots(_scene),
                    NoteField(_scene, controller: _note, onSend: _act),
                    Positioned(
                      left: action.left * s,
                      top: action.top * s,
                      width: action.width * s,
                      height: action.height * s,
                      child: WriteAction(_scene, onTap: _act),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
