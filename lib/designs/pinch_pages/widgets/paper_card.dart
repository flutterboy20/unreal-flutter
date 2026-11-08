import 'package:flutter/widgets.dart';

import '../theme.dart';

/// The off-white rounded card every page collage is made of.
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.color = PinchPagesColors.paper,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 14),
  });

  final Widget child;
  final Color color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(PinchPagesSpace.miniRadius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F5A2A3A),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
