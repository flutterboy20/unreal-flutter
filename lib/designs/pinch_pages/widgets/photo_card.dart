import 'package:flutter/widgets.dart';

import '../theme.dart';

/// A rounded photo print with a soft drop shadow.
class PhotoCard extends StatelessWidget {
  const PhotoCard({
    super.key,
    required this.asset,
    this.alignment = Alignment.center,
    this.cacheWidth = 520,
  });

  final String asset;
  final Alignment alignment;
  final int cacheWidth;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PinchPagesColors.paper,
        borderRadius: BorderRadius.circular(PinchPagesSpace.miniRadius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x295A2A3A),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(PinchPagesSpace.miniRadius),
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          alignment: alignment,
          cacheWidth: cacheWidth,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}
