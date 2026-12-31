import 'package:flutter/material.dart';

import '../motion.dart';
import '../theme.dart';

/// Says which side of the rack is in front, or which card is out.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});

  final ValueNotifier<String> status;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0x2B6B4A33),
        borderRadius: BorderRadius.all(Radius.circular(PostcardRackSpace.pillRadius)),
      ),
      child: AnimatedSize(
        duration: PostcardRackMotion.label,
        curve: Curves.easeOutCubic,
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 6, 9, 6),
          child: ValueListenableBuilder(
            valueListenable: status,
            builder: (context, text, _) => AnimatedSwitcher(
              duration: PostcardRackMotion.label,
              switchInCurve: Curves.easeOut,
              switchOutCurve: const Interval(0.5, 1, curve: Curves.easeOut),
              layoutBuilder: (current, previous) => Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final p in previous) Positioned(left: 0, top: 0, child: p),
                  ?current, //
                ],
              ),
              child: Text(text, key: ValueKey(text), maxLines: 1, softWrap: false, style: PostcardRackText.status),
            ),
          ),
        ),
      ),
    );
  }
}
