import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/playback_preferences_storage.dart';
import '../../domain/models/playback_preferences.dart';

class PlaybackPreferencesController extends AsyncNotifier<PlaybackPreferences> {
  PlaybackPreferencesStorage get _storage =>
      ref.read(playbackPreferencesStorageProvider);

  @override
  Future<PlaybackPreferences> build() async => _storage.load();

  Future<void> setLanguages({
    required String primary,
    required String fallback,
    bool markSetupComplete = true,
  }) async {
    final normPrimary = normalizeLanguageCode(primary) ?? 'en';
    final normFallback = normalizeLanguageCode(fallback) ?? 'en';
    final current = state.valueOrNull ?? const PlaybackPreferences();
    final next = current.copyWith(
      primaryLanguage: normPrimary,
      fallbackLanguage: normFallback,
      hasCompletedLanguageSetup:
          markSetupComplete || current.hasCompletedLanguageSetup,
    );
    state = AsyncData(next);
    await _storage.save(next);
  }

  Future<void> markLanguageSetupComplete() async {
    final current = state.valueOrNull ?? const PlaybackPreferences();
    if (current.hasCompletedLanguageSetup) return;
    final next = current.copyWith(hasCompletedLanguageSetup: true);
    state = AsyncData(next);
    await _storage.save(next);
  }

  Future<void> setAutoPlayNext(bool enabled) async {
    final current = state.valueOrNull ?? const PlaybackPreferences();
    final next = current.copyWith(autoPlayNextEpisode: enabled);
    state = AsyncData(next);
    await _storage.save(next);
  }

  Future<void> setSubtitleScale(double scale) => setPresentation(scale: scale);

  Future<void> setPresentation(
      {double? scale,
      double? height,
      double? background,
      int? color,
      int? seek}) async {
    final current = state.valueOrNull ?? await future;
    final next = current.copyWith(
      subtitleScale: scale?.clamp(.6, 2.0),
      subtitleHeight: height?.clamp(0.0, 1.0),
      subtitleBackground: background?.clamp(0.0, 1.0),
      subtitleColor: color?.clamp(0, 2),
      seekSeconds: PlaybackPreferences.seekOptions.contains(seek) ? seek : null,
    );
    if (current == next) return;
    state = AsyncData(next);
    await _storage.save(next);
  }

  Future<void> setVolumeBoostPercent(int percent) async {
    final clamped = percent.clamp(
      PlaybackPreferences.minVolumeBoostPercent,
      PlaybackPreferences.maxVolumeBoostPercent,
    );
    final current = state.valueOrNull ?? const PlaybackPreferences();
    if (current.volumeBoostPercent == clamped) return;
    final next = current.copyWith(volumeBoostPercent: clamped);
    state = AsyncData(next);
    await _storage.save(next);
  }

  Future<void> setHardwareDecoding(bool enabled) async {
    final current = state.valueOrNull ?? const PlaybackPreferences();
    final next = current.copyWith(hardwareDecoding: enabled);
    state = AsyncData(next);
    await _storage.save(next);
  }

  Future<void> setAutoSkipIntroRecap(bool enabled) async {
    final current = state.valueOrNull ?? const PlaybackPreferences();
    final next = current.copyWith(autoSkipIntroRecap: enabled);
    state = AsyncData(next);
    await _storage.save(next);
  }

  Future<void> setAutoSkipOutro(bool enabled) async {
    final current = state.valueOrNull ?? const PlaybackPreferences();
    final next = current.copyWith(autoSkipOutro: enabled);
    state = AsyncData(next);
    await _storage.save(next);
  }
}

final playbackPreferencesControllerProvider =
    AsyncNotifierProvider<PlaybackPreferencesController, PlaybackPreferences>(
  PlaybackPreferencesController.new,
);
