import 'package:flutter/widgets.dart';

import 'design_entry.dart';
import 'showcase/showcase_driver.dart';
import 'showcase/touch_indicator.dart';

/// Hosts one design. With [autoplay] it runs the design's showcase script,
/// drawing a fake finger so screen recordings show what is being tapped.
/// With [loop] the design is rebuilt from scratch and the script repeats.
class DesignHost extends StatefulWidget {
  const DesignHost({
    super.key,
    required this.entry,
    this.autoplay = false,
    this.loop = false,
  });

  final DesignEntry entry;
  final bool autoplay;
  final bool loop;

  @override
  State<DesignHost> createState() => _DesignHostState();
}

class _DesignHostState extends State<DesignHost> {
  ShowcaseDriver? _driver;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    if (widget.autoplay && widget.entry.showcase != null) {
      _driver = ShowcaseDriver(viewId: () => View.of(context).viewId);
      WidgetsBinding.instance.addPostFrameCallback((_) => _play());
    }
  }

  Future<void> _play() async {
    final driver = _driver!;
    try {
      while (mounted) {
        await driver.wait(700);
        await widget.entry.showcase!(driver);
        if (!widget.loop) break;
        await driver.wait(1200);
        setState(() => _run++);
        await WidgetsBinding.instance.endOfFrame;
      }
    } on ShowcaseCancelled {
      // Host was closed mid-script.
    }
  }

  @override
  void dispose() {
    _driver?.cancel();
    _driver?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final driver = _driver;
    return Stack(
      fit: StackFit.expand,
      children: [
        KeyedSubtree(
          key: ValueKey(_run),
          child: Builder(builder: widget.entry.builder),
        ),
        if (driver != null)
          IgnorePointer(child: TouchIndicator(pointer: driver.pointer)),
      ],
    );
  }
}
