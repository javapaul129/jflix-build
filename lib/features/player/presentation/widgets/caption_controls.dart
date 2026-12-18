import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../preferences/domain/models/playback_preferences.dart';
import '../../../preferences/presentation/controllers/playback_preferences_controller.dart';

const _inks = [Colors.white, Color(0xffffe476), Color(0xff95f4ff)];

/// Position the whole laid-out cue within the safe area. At either extreme
/// multiple lines grow inward rather than running off the top or bottom.
class CaptionView extends StatelessWidget {
  const CaptionView(
      {super.key,
      required this.text,
      required this.prefs,
      this.preview = false});
  final String text;
  final PlaybackPreferences prefs;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return IgnorePointer(child: LayoutBuilder(builder: (_, box) {
      final base =
          preview ? 14.0 : (box.biggest.shortestSide * .053).clamp(17.0, 36.0);
      return Padding(
        padding: EdgeInsets.symmetric(
            horizontal: box.maxWidth * .045, vertical: preview ? 6 : 12),
        child: Align(
          alignment: Alignment(0, 1 - 2 * prefs.subtitleHeight),
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * .91),
                  child: Text(text.trim(),
                      textAlign: TextAlign.center,
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                          color: _inks[prefs.subtitleColor],
                          fontSize: base * prefs.subtitleScale,
                          height: 1.28,
                          fontWeight: FontWeight.w600,
                          backgroundColor: Colors.black
                              .withValues(alpha: prefs.subtitleBackground),
                          shadows: const [
                            Shadow(blurRadius: 4, color: Colors.black),
                            Shadow(
                                offset: Offset(0, 1.5),
                                blurRadius: 2,
                                color: Colors.black)
                          ])))),
        ),
      );
    }));
  }
}

Future<void> showCaptionEditor(BuildContext context) => showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => const Dialog(
          insetPadding: EdgeInsets.all(12),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(width: 610, height: 440, child: CaptionEditor())),
    );

class CaptionEditor extends ConsumerWidget {
  const CaptionEditor({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs =
        ref.watch(playbackPreferencesControllerProvider).valueOrNull ??
            const PlaybackPreferences();
    final save = ref
        .read(playbackPreferencesControllerProvider.notifier)
        .setPresentation;
    final sample = DecoratedBox(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xff325170),
                  Color(0xffb07878),
                  Color(0xff342237),
                  Color(0xff111524)
                ])),
        child: CaptionView(
            text: 'Just one more episode.', prefs: prefs, preview: true));
    Widget control(String label, double value, ValueChanged<double> change,
            {double min = 0, double max = 1, int steps = 20}) =>
        Column(children: [
          Row(children: [
            Expanded(child: Text(label)),
            Text('${(value * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.w700))
          ]),
          Semantics(
              label: label,
              child: Slider(
                  key: ValueKey(label),
                  value: value,
                  min: min,
                  max: max,
                  divisions: steps,
                  onChanged: change)),
        ]);
    final fields = ListView(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        children: [
          control('Text size', prefs.subtitleScale, (v) => save(scale: v),
              min: .6, max: 2, steps: 28),
          control('Height from bottom', prefs.subtitleHeight,
              (v) => save(height: v),
              steps: 50),
          control('Background opacity', prefs.subtitleBackground,
              (v) => save(background: v)),
          Wrap(spacing: 8, children: [
            for (int i = 0; i < _inks.length; i++)
              ChoiceChip(
                  label: Text(['White', 'Yellow', 'Cyan'][i],
                      style: TextStyle(color: _inks[i])),
                  selectedColor: const Color(0xff3c3544),
                  selected: i == prefs.subtitleColor,
                  onSelected: (_) => save(color: i)),
          ]),
        ]);
    return Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
        child: Column(children: [
          Row(children: [
            const Expanded(
                child: Text('Subtitles',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            TextButton(
                onPressed: () =>
                    save(scale: 1, height: .08, background: .45, color: 0),
                child: const Text('Reset')),
            IconButton(
                tooltip: 'Done',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.check_rounded)),
          ]),
          Expanded(child: LayoutBuilder(builder: (_, box) {
            if (box.maxWidth >= 452) {
              return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: sample),
                    const SizedBox(width: 12),
                    Expanded(child: fields)
                  ]);
            }
            return Column(children: [
              SizedBox(height: box.maxHeight * .32, child: sample),
              const SizedBox(height: 8),
              Expanded(child: fields)
            ]);
          })),
        ]));
  }
}

class SeekIntervalPicker extends ConsumerWidget {
  const SeekIntervalPicker({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref
            .watch(playbackPreferencesControllerProvider)
            .valueOrNull
            ?.seekSeconds ??
        10;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Skip interval',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            for (final n in PlaybackPreferences.seekOptions)
              ButtonSegment(value: n, label: Text('${n}s'))
          ],
          selected: {current},
          onSelectionChanged: (v) => ref
              .read(playbackPreferencesControllerProvider.notifier)
              .setPresentation(seek: v.first)),
    ]);
  }
}
