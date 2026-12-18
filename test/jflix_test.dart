import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel/core/constants/app_links.dart';
import 'package:pixel/core/theme/app_theme.dart';
import 'package:pixel/features/home/presentation/controllers/home_controller.dart';
import 'package:pixel/features/home/presentation/widgets/top_nav.dart';
import 'package:pixel/features/home/presentation/widgets/pixel_bottom_nav.dart';
import 'package:pixel/features/player/presentation/widgets/caption_controls.dart';
import 'package:pixel/features/player/presentation/widgets/open_link.dart';
import 'package:pixel/features/player/presentation/widgets/playback_gestures.dart';
import 'package:pixel/features/preferences/data/playback_preferences_storage.dart';
import 'package:pixel/features/preferences/domain/models/playback_preferences.dart';
import 'package:pixel/features/preferences/presentation/controllers/playback_preferences_controller.dart';
import 'package:pixel/features/profile/presentation/screens/about_screen.dart';

Widget page(Widget body) => ProviderScope(
    child: MaterialApp(theme: AppTheme.dark(), home: Scaffold(body: body)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      'the video URL field rejects local files, inline credentials and incomplete links',
      () {
    for (final link in [
      'file:///etc/hosts',
      'https://',
      'https://user:pass@host/path',
      'example.com'
    ]) {
      expect(mediaUri(link), isNull);
    }
    expect(
        mediaUri(' https://example.org/title.m3u8?a=1 ')?.path, '/title.m3u8');
  });

  test('all subtitle choices and the seek interval survive atomic reload',
      () async {
    final dir = await Directory.systemTemp.createTemp('jflix-prefs');
    addTearDown(() => dir.delete(recursive: true));
    final store = PlaybackPreferencesStorage(
        fileOverride: File('${dir.path}/prefs.json'));
    final container = ProviderContainer(overrides: [
      playbackPreferencesStorageProvider.overrideWithValue(store)
    ]);
    addTearDown(container.dispose);
    await container.read(playbackPreferencesControllerProvider.future);
    final controller =
        container.read(playbackPreferencesControllerProvider.notifier);
    await controller.setPresentation(
        scale: 1.8, height: .72, background: .7, color: 2, seek: 30);
    await controller.setLanguages(primary: 'en', fallback: 'es');
    final saved = await store.load();
    expect(saved.subtitleScale, 1.8);
    expect(saved.subtitleHeight, .72);
    expect(saved.subtitleBackground, .7);
    expect(saved.subtitleColor, 2);
    expect(saved.seekSeconds, 30);
    expect(saved.fallbackLanguage, 'es');
    final bad = PlaybackPreferences.fromJson({
      'subtitleScale': 7,
      'subtitleHeight': -1,
      'subtitleColor': 42,
      'subtitleBackground': 5,
      'seekSeconds': 48
    });
    expect(bad.subtitleColor, 0);
    expect(bad.subtitleScale, 2);
    expect(bad.subtitleHeight, 0);
    expect(bad.subtitleBackground, 1);
    expect(bad.seekSeconds, 10);
  });

  testWidgets(
      'left brightness and right volume route direction, display actual percentage and restore',
      (tester) async {
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(PlaybackGestures.channel, (c) async {
      calls.add(c);
      if (c.method == 'restore') return null;
      return c.arguments['brightness'] == true ? 83 : 31;
    });
    addTearDown(() =>
        messenger.setMockMethodCallHandler(PlaybackGestures.channel, null));
    int taps = 0;
    final seeks = <int>[];
    Widget surface(bool locked) => page(PlaybackGestures(
        locked: locked,
        onTap: () => taps++,
        onSeek: seeks.add,
        onZoom: (_) {}));
    await tester.pumpWidget(surface(false));
    await tester.dragFrom(const Offset(120, 350), const Offset(0, -150));
    await tester.pump();
    expect(calls.last.arguments['brightness'], isTrue);
    expect(calls.last.arguments['delta'], greaterThan(0));
    expect(find.text('83%'), findsOneWidget);
    await tester.dragFrom(const Offset(685, 210), const Offset(0, 154));
    await tester.pump();
    expect(calls.last.arguments['brightness'], isFalse);
    expect(calls.last.arguments['delta'], lessThan(0));
    expect(find.text('31%'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('31%'), findsNothing);
    final count = calls.length;
    await tester.dragFrom(const Offset(220, 300), const Offset(182, 9));
    expect(calls.length, count);
    await tester.tapAt(const Offset(400, 300));
    expect(taps, 1);
    for (final x in [110.0, 700.0]) {
      await tester.tapAt(Offset(x, 300));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(Offset(x, 300));
      await tester.pump(const Duration(milliseconds: 320));
    }
    expect(seeks, [-1, 1]);
    await tester.pumpWidget(surface(true));
    await tester.dragFrom(const Offset(600, 250), const Offset(0, -120));
    expect(calls.length, count);
    await tester.pumpWidget(const SizedBox());
    expect(calls.last.method, 'restore');
  });

  for (final size in [
    const Size(320, 568),
    const Size(740, 360),
    const Size(1024, 768)
  ]) {
    testWidgets('live captions move and scale within safe bounds on $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const cue = 'This line stays visible.\nEven on a short screen.';
      Future<Rect> arrange(double height, double scale) async {
        await tester.pumpWidget(page(CaptionView(
            text: cue,
            prefs: PlaybackPreferences(
                subtitleHeight: height, subtitleScale: scale))));
        return tester.getRect(find.text(cue));
      }

      final low = await arrange(0, .7);
      final high = await arrange(1, 1.6);
      expect(low.bottom, lessThanOrEqualTo(size.height));
      expect(high.top, greaterThanOrEqualTo(0));
      expect(high.top, lessThan(low.top));
      expect(high.height, greaterThan(low.height));
      expect(tester.takeException(), isNull);
    });

    testWidgets('caption editor and responsive navigation on $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(page(Builder(
          builder: (context) => TextButton(
              onPressed: () => showCaptionEditor(context),
              child: const Text('Edit')))));
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      final sample = find.text('Just one more episode.');
      final start = tester.getCenter(sample).dy;
      final slider = find.byKey(const ValueKey('Height from bottom'));
      await tester.ensureVisible(slider);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(slider));
      await tester.pumpAndSettle();
      expect(tester.getCenter(sample).dy, lessThan(start));
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(tester.getCenter(sample).dy, closeTo(start, 1));
      await tester.tap(find.byTooltip('Done'));
      await tester.pumpAndSettle();
      expect(sample, findsNothing);
      PixelTab? tab;
      HomeFilter? filter;
      await tester.pumpWidget(page(Column(children: [
        TopNav(
            filter: HomeFilter.home,
            onFilter: (f) => filter = f,
            onOpenLink: () {}),
        const Spacer(),
        PixelBottomNav(current: PixelTab.home, onChanged: (t) => tab = t),
      ])));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Movies'));
      await tester.tap(find.text('Search'));
      expect(tab, PixelTab.search);
      expect(filter, HomeFilter.movies);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('About has correct credit and license, no GitHub link',
      (tester) async {
    await tester.pumpWidget(page(const AboutJFlix()));
    await tester.pumpAndSettle();
    expect(find.text('John Paul T. Camerino'), findsOneWidget);
    expect(AppLinks.facebook, 'https://www.facebook.com/johnpaul.camerino');
    expect(find.textContaining('GitHub'), findsNothing);
    await tester.ensureVisible(find.text('GNU GPL v3'));
    await tester.tap(find.text('GNU GPL v3'));
    await tester.pumpAndSettle();
    expect(find.textContaining('GNU GENERAL PUBLIC LICENSE'), findsOneWidget);
  });
}
