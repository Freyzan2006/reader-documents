import 'dart:ui';

/// Colors drawn over a document page. A page is paper whatever the app
/// theme, so these must read on white or yellowed scans: the theme's own
/// translucent tints vanish there in dark mode.
abstract final class PageMarkColors {
  static const searchMatch = Color(0x66FFC107);
  static const activeSearchMatch = Color(0xA6FF6D00);
  static const selection = Color(0x29111111);
  static const handle = Color(0xFF111111);
}
