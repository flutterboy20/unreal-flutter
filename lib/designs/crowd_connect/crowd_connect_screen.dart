import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/connect_button.dart';
import 'widgets/crowd_field.dart';

/// A crowd of people nearby that folds itself into your QR code.
class CrowdConnectScreen extends StatefulWidget {
  const CrowdConnectScreen({super.key});

  @override
  State<CrowdConnectScreen> createState() => _CrowdConnectScreenState();
}

class _CrowdConnectScreenState extends State<CrowdConnectScreen> with SingleTickerProviderStateMixin {
  late final _morph = AnimationController(
    vsync: this,
    duration: CrowdConnectMotion.morph,
    reverseDuration: CrowdConnectMotion.unmorph,
  );
  bool _connected = false;

  void _toggle() {
    setState(() => _connected = !_connected);
    _connected ? _morph.forward() : _morph.reverse();
  }

  @override
  void dispose() {
    _morph.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [CrowdConnectColors.bgTop, CrowdConnectColors.bgBottom],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(child: CrowdField(key: CrowdConnectKeys.field, morph: _morph)),
              Positioned(
                left: 0,
                right: 0,
                bottom: CrowdConnectSpace.bottom,
                child: Center(
                  child: ConnectButton(buttonKey: CrowdConnectKeys.cta, connected: _connected, onTap: _toggle),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
