import 'package:flutter/widgets.dart';

import '../../../core/widgets/pressable.dart';
import '../theme.dart';

/// Round dark-glass icon button (the ··· , aperture and + buttons).
class GlassCircle extends StatelessWidget {
  const GlassCircle({
    super.key,
    required this.size,
    required this.child,
    this.onTap,
  });

  final double size;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap ?? () {},
      scale: 0.9,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: WorldDialColors.glass,
          shape: BoxShape.circle,
          border: Border.fromBorderSide(
            BorderSide(color: WorldDialColors.hairline),
          ),
        ),
        child: child,
      ),
    );
  }
}
