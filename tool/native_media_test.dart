import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';

/// Optional real-time playback smoke test. Provide LIBMPV_PATH, and serve
/// v.mp4 (256x144, H.264 + AAC, over 35 seconds) and t.srt on localhost:8989.
/// The first SRT cue should contain "JFlix subtitle check" for 30 seconds.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('native decoder, external subtitles, speed, seek and pause', () async {
    MediaKit.ensureInitialized(libmpv: Platform.environment['LIBMPV_PATH']);
    final player = Player(
        configuration: const PlayerConfiguration(
            libass: false,
            bufferSize: 16 * 1024 * 1024,
            logLevel: MPVLogLevel.error));
    addTearDown(player.dispose);
    final native = player.platform as NativePlayer;
    await native.setProperty('ao', 'null');
    await native.setProperty('vid', 'auto');
    await native.setProperty('sub-visibility', 'no');
    await native.setProperty('sub-auto', 'no');
    Future<void> waitFor(bool Function() ready) async {
      for (var i = 0; i < 120 && !ready(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(ready(), isTrue, reason: player.state.toString());
    }

    await player.open(Media('http://127.0.0.1:8989/v.mp4'));
    await waitFor(() =>
        player.state.position.inMilliseconds > 400 &&
        player.state.width != null);
    expect(player.state.width, 256);
    expect(player.state.height, 144);
    expect(player.state.tracks.audio.any((t) => t.codec == 'aac'), isTrue);
    await player
        .setSubtitleTrack(SubtitleTrack.uri('http://127.0.0.1:8989/t.srt'));
    await waitFor(
        () => player.state.subtitle.join().contains('JFlix subtitle check'));
    await player.setRate(1.5);
    await waitFor(() => player.state.rate == 1.5);
    await player.seek(const Duration(seconds: 20));
    await waitFor(() => player.state.position.inSeconds >= 19);
    await player.pause();
    await waitFor(() => !player.state.playing);
    await player.seek(const Duration(seconds: 5));
    await waitFor(() =>
        player.state.position.inSeconds >= 4 &&
        player.state.position.inSeconds < 8);
    await player.play();
    await waitFor(
        () => player.state.position.inSeconds >= 6 && player.state.playing);
    await player.setSubtitleTrack(SubtitleTrack.no());
    await waitFor(() => player.state.subtitle.join().isEmpty);
  }, timeout: const Timeout(Duration(seconds: 85)));
}
