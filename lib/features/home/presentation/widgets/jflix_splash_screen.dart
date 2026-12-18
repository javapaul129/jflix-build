import 'dart:async';
import 'package:flutter/material.dart';
import 'pixel_brand.dart';

class JFlixSplashScreen extends StatefulWidget {
  const JFlixSplashScreen(
      {super.key, required this.isHomeReady, required this.onFinished});
  final bool isHomeReady;
  final VoidCallback onFinished;
  @override
  State<JFlixSplashScreen> createState() => _SplashState();
}

class _SplashState extends State<JFlixSplashScreen> {
  Timer? _deadline;
  @override
  void initState() {
    super.initState();
    _deadline = Timer(const Duration(milliseconds: 850), widget.onFinished);
  }

  @override
  void didUpdateWidget(JFlixSplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHomeReady && !oldWidget.isHomeReady) {
      _deadline?.cancel();
      _deadline = Timer(const Duration(milliseconds: 120), widget.onFinished);
    }
  }

  @override
  void dispose() {
    _deadline?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
      color: const Color(0xff0d0d15),
      child: Center(
          child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              tween: Tween(begin: .65, end: 1),
              builder: (_, value, child) => Opacity(
                  opacity: value,
                  child: Transform.scale(scale: value, child: child)),
              child: const PixelMark(height: 51))));
}
