import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors.
abstract final class CrowdConnectColors {
  static const bgTop = Color(0xFFF7F4F8);
  static const bgBottom = Color(0xFFFDFDFD);

  /// Avatar disks, far (pale) to near (deep).
  static const diskPale = Color(0xFFDDE0F3);
  static const diskDeep = Color(0xFFAAB6E6);

  /// QR dots.
  static const dots = [Color(0xFF5B7FE0), Color(0xFF7C93D8), Color(0xFF9AA7C9), Color(0xFF6A86E6)];

  static const ink = Color(0xFF111015);
  static const label = Color(0xFF2F2E34);
  static const button = Color(0xFFFFFFFF);
  static const buttonShadow = Color(0x1A3C3C5A);
  static const ripple = Color(0xFF7C93D8);
}

/// Type scale, in the closest Google Font.
abstract final class CrowdConnectText {
  static TextStyle get label => GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.9,
    color: CrowdConnectColors.label,
  );
}

/// Geometry, in logical px at 393 wide.
abstract final class CrowdConnectSpace {
  static const buttonSize = 60.0;
  static const labelGap = 14.0;
  static const bottom = 36.0;
  static const qrSize = 234.0;
  static const dotRadius = 4.3;
  /// Avatar disc at the cylinder's axis depth; perspective scales it.
  static const avatar = 34.0;
}
