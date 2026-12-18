import 'package:flutter/painting.dart';

/// All typography is local, so metadata can render immediately offline.
class DetailsText {
  DetailsText._();
  static bool get areFontsReady => true;
  static Future<void> ensurePreloaded() async {}

  static TextStyle inter({
    required double size,
    FontWeight weight = FontWeight.w400,
    Color color = const Color(0xFFFFFFFF),
    double? height,
  }) =>
      TextStyle(fontSize: size, fontWeight: weight, color: color, height: height);

  static TextStyle syncopate(double size, double lineHeight, Color color) => TextStyle(fontFamily: 'Inter',
        fontSize: size,
        height: lineHeight / size,
        fontWeight: FontWeight.w700,
        color: color,
      );

  /// Every style the details screen uses, so they can be fetched in one call.
  static final List<TextStyle> preloadStyles = [
    inter(size: 11),
    inter(size: 12),
    inter(size: 12, weight: FontWeight.w600),
    inter(size: 14),
    inter(size: 14.5),
    inter(size: 13.5, weight: FontWeight.w600),
    inter(size: 14, weight: FontWeight.w600),
    inter(size: 14, weight: FontWeight.w700),
    inter(size: 15, weight: FontWeight.w500),
    inter(size: 16, weight: FontWeight.w700),
    syncopate(34, 37, const Color(0xFFFFFFFF)),
    syncopate(23, 28, const Color(0xFFFFFFFF)),
    syncopate(8, 10, const Color(0xFFFFFFFF)),
  ];
}
