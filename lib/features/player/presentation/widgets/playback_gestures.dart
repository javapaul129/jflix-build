import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A single scale recognizer owns one-finger level drags and two-finger zoom.
/// The HUD is a sibling above this layer, so a seekbar drag cannot change volume.
class PlaybackGestures extends StatefulWidget {
  const PlaybackGestures(
      {super.key,
      required this.onTap,
      required this.onSeek,
      required this.onZoom,
      required this.locked});
  final VoidCallback onTap;
  final ValueChanged<int> onSeek;
  final ValueChanged<bool> onZoom;
  final bool locked;
  static const channel = MethodChannel('jflix/levels');
  @override
  State<PlaybackGestures> createState() => _PlaybackGesturesState();
}

class _PlaybackGesturesState extends State<PlaybackGestures> {
  int _sequence = 0;
  bool _zoom = false, _multi = false, _vertical = false, _horizontal = false;
  Offset _start = Offset.zero;
  Timer? _fade;
  bool _light = false;
  int? _percent;
  bool _failed = false;
  bool _show = false;
  bool _sending = false;
  double? _queued;

  void _begin(ScaleStartDetails d) {
    _sequence++;
    _zoom = _vertical = _horizontal = false;
    _multi = d.pointerCount > 1;
    _start = d.localFocalPoint;
    _light = _start.dx < context.size!.width / 2;
    _queued = null;
    if (_show) setState(() => _show = false);
  }

  void _move(ScaleUpdateDetails d) {
    if (widget.locked) return;
    if (d.pointerCount > 1) _multi = true;
    if (_multi) {
      if (!_zoom && (d.scale - 1).abs() > .16) {
        _zoom = true;
        HapticFeedback.selectionClick();
        widget.onZoom(d.scale > 1);
      }
      return;
    }
    final delta = d.localFocalPoint - _start;
    if (!_vertical && !_horizontal) {
      if (delta.distance < 9) return;
      _vertical = delta.dy.abs() > delta.dx.abs() * 1.3;
      _horizontal = !_vertical;
    }
    if (!_vertical) return;
    _queued = (-delta.dy / (context.size!.height * .72)).clamp(-1.0, 1.0);
    if (!_sending) unawaited(_send());
  }

  // Only send the newest value while a previous platform call is in flight.
  Future<void> _send() async {
    _sending = true;
    while (mounted && !widget.locked && _queued != null) {
      final id = _sequence;
      final amount = _queued;
      _queued = null;
      int? current;
      try {
        current = await PlaybackGestures.channel.invokeMethod<int>('adjust', {
          'id': id,
          'brightness': _light,
          'delta': amount,
        });
      } on PlatformException {
        current = null;
      } on MissingPluginException {
        current = null;
      }
      if (!mounted || widget.locked || id != _sequence) continue;
      if (!_show || current != _percent) {
        setState(() {
          _percent = current;
          _failed = current == null;
          _show = true;
        });
      }
      _fade?.cancel();
      _fade = Timer(const Duration(milliseconds: 850), () {
        if (mounted) setState(() => _show = false);
      });
    }
    _sending = false;
  }

  @override
  void dispose() {
    _fade?.cancel();
    unawaited(PlaybackGestures.channel
        .invokeMethod<void>('restore')
        .catchError((Object _) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onScaleStart: widget.locked ? null : _begin,
        onScaleUpdate: widget.locked ? null : _move,
        child: Stack(fit: StackFit.expand, children: [
          Row(children: [
            for (final side in [-1, 0, 1])
              Expanded(
                  flex: side == 0 ? 2 : 4,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onTap,
                    onDoubleTap: widget.locked || side == 0
                        ? null
                        : () => widget.onSeek(side),
                  )),
          ]),
          if (_show && !widget.locked)
            IgnorePointer(
                child: Align(
              alignment: Alignment(_light ? -.80 : .80, -.12),
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: const Color(0xd8101018),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: Colors.white24)),
                  child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(
                            _light
                                ? Icons.light_mode_rounded
                                : _percent == 0
                                    ? Icons.volume_off_rounded
                                    : Icons.volume_up_rounded,
                            size: 23),
                        if (!_failed) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                              height: 72,
                              width: 5,
                              child: RotatedBox(
                                  quarterTurns: -1,
                                  child: LinearProgressIndicator(
                                      value: _percent! / 100,
                                      borderRadius: BorderRadius.circular(3),
                                      backgroundColor: Colors.white24,
                                      color: Colors.white))),
                        ],
                        const SizedBox(height: 10),
                        Text(_failed ? 'Unavailable' : '$_percent%',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()])),
                      ]))),
            )),
        ]),
      );
}
