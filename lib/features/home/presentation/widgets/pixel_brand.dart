import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class PixelAppIcon extends StatelessWidget {
  const PixelAppIcon({super.key, this.size = 96});
  final double size;
  @override
  Widget build(BuildContext context) => ClipRRect(
      borderRadius: BorderRadius.circular(size * .23),
      child: Image.asset('assets/ic_launcher.png',
          width: size, height: size, semanticLabel: 'JFlix'));
}

class PixelMark extends StatelessWidget {
  const PixelMark({super.key, this.fullCanvas = false, this.height = 26});
  final bool fullCanvas;
  final double height;
  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset(fullCanvas ? 'assets/j-mark.svg' : 'assets/jflix.svg',
          height: height, semanticsLabel: 'JFlix');
}
