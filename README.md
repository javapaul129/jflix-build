<img alt="JFlix" src="assets/jflix.svg" width="200">

# JFlix for Android

**Version 2.0.1 (5)** · Android application ID `app.jflix.client`

Design and development of the JFlix edition by [John Paul T. Camerino](https://www.facebook.com/johnpaul.camerino).

## Download

Download the latest Android APK from the [JFlix Releases](https://github.com/javapaul129/jflix-build/releases). The arm64 APK is recommended for most modern Android phones.

## Features

### Movies, TV, and catalog browsing
- Browse public movie and TV metadata through Cinemeta.
- Connect a TMDB account for TMDB-powered catalog features.
- View titles, artwork, descriptions, and episode information where available from the selected catalog or provider.

### Providers and addons
- Eight default CloudStream repositories are bundled with the app: Megix, CNC, Phisher, Cinephile, Reflex, Raghav, AllForU, and CloudStream Providers.
- Bundled repositories are unpacked on first launch, with automatic background fallback if a repository was unreachable during the build.
- Add and manage trusted Stremio addons.
- Fast stream scanning with higher foreground concurrency, provider deduplication, healthy-provider prioritization, tighter timeouts, and resumable scan sessions.
- Only use media, addons, and providers you are authorized to access. CloudStream extensions run third-party code inside the app process, so review publishers before adding custom repositories.

### Direct playback
- Open a direct video URL from **Home → Open link**.
- Add an external SRT or WebVTT subtitle URL.
- HTTPS is supported for private links, and HTTP is accepted for local media servers.
- Saved playback position can be restored when the same video URL is opened again.

### Player experience
- Swipe on the left side to adjust player brightness.
- Swipe on the right side to adjust volume, including volume boost up to 300%.
- Double-tap the left or right side to skip backward or forward by 5, 10, 15, or 30 seconds.
- Tap the center to show or hide controls.
- Lock the player to prevent accidental touches.
- Pinch to switch video fit mode.
- Choose available audio and subtitle tracks where supported by the source.

### Subtitle customization
- Resize subtitle text from 60% to 200%.
- Move subtitles vertically.
- Choose white, yellow, or cyan text.
- Adjust subtitle background opacity.
- Reset subtitle appearance to defaults at any time.

### Personalization and privacy
- Local preferences for playback, skip interval, and subtitle appearance.
- No JFlix account is required for direct-link playback.
- TMDB account connection is optional and completed through browser approval.

## What is new in JFlix 2.0.1

- Improved volume booster using native playback volume up to 300%, designed to prevent the refresh and audio-loss issue from the earlier booster.
- Faster first stream scan through improved provider concurrency, deduplication, prioritization, timeout handling, and more responsive scan updates.
- All eight default CloudStream repositories are now bundled at build time for a smoother first launch.
- Improved handling of resumable stream scans and HLS runtime checks to reduce false-positive stream drops.

## Start watching

Open **Home → Open link** and enter a direct video URL. For external captions, enter a second URL pointing to an SRT or WebVTT file. Use HTTPS for private links. JFlix accepts HTTP for local media servers. Opening the same video URL again lets the player look up your saved position using a hash of the URL.

Browse public film and TV metadata with Cinemeta. Open **My JFlix → Addons** to manage the pre-installed default CloudStream repositories (Megix, CNC, Phisher, Cinephile, Reflex, Raghav, AllForU, and CloudStream Providers — bundled at build time via `tool/bundle_default_repos.py` and unpacked on first launch, with automatic background fallback if any repo was unreachable during build) or add trusted Stremio addons. Only use media and providers you are authorized to access. CloudStream extensions run third-party code in the app process. Review the publisher before adding custom repositories.

For TMDB account features, choose **Connect TMDB** and approve the sign-in request in your browser (just like OpenFlix). A default TMDB v3 catalog key is preconfigured for out-of-the-box login, and `--dart-define=TMDB_API_KEY=...` can still override it at build time. This product uses the TMDB API but is not endorsed or certified by TMDB.

## Player controls

| Gesture or setting | Result |
|---|---|
| Swipe vertically on the left | Adjust the brightness of the player window. Leaving the player restores the prior setting. |
| Swipe vertically on the right | Adjust Android media volume. This setting continues after leaving playback. |
| Double-tap the left or right side | Skip back or forward. Select 5, 10, 15 or 30 seconds under Skip interval. |
| Tap the center | Show or hide controls. Lock blocks accidental adjustments. |
| Pinch | Switch the video fit mode. |
| Subtitle appearance | Preview text between 60% and 200%, move it vertically, select white, yellow or cyan, and adjust background opacity. Reset restores the defaults. |

Subtitle appearance and skip interval are also available under **My JFlix**. Text controls apply to decoded text cues. Bitmap tracks use the player's native renderer. Captions baked into video frames cannot be changed. Available audio tracks, subtitles, seek support and subsequent episodes depend on the source.

## Build and test

This edition was built with Flutter 3.50.3, Dart 3.14.3, JDK 21, Gradle 9.3.1, Android Gradle Plugin 9.1.1 and Kotlin 2.4.0. Install the Android SDK, Android platform 37, Build Tools 36.0.0, platform tools and Flutter's matching NDK (28.2.13676358). Accept the applicable SDK licenses. Gradle downloads Android libraries from Google, Maven Central, JitPack and Flutter. The media_kit Android dependency downloads native playback libraries during a clean build. Keep the included lockfile. The internal Dart package name remains `pixel` for import compatibility.

Run these commands from the extracted JFlix folder.

```sh
flutter doctor -v
flutter pub get
dart analyze lib test
flutter test --concurrency=2
flutter build apk --release --target-platform android-arm,android-arm64,android-x64
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. For a test build without a signing configuration, Gradle uses the Android debug signing key. To publish updates, create a private signing key you control and keep a secure backup. Configure `android/key.properties` with `storeFile` (absolute path), `storePassword`, `keyAlias` and `keyPassword` before building. Do not distribute the properties file or private key. All upgrades must use the same application ID and signing certificate. A build using a different certificate requires uninstalling the existing JFlix build, which removes local data.

The optional build flag `--dart-define=TMDB_API_KEY=...` overrides the built-in default catalog key at compile time. Compiled values can be extracted from APKs.

## Source and notices

This is a modified distribution of OpenFlix v1.1.1 by Husnain-code-byte and contributors, revision `f3c9926186d831ec87b73ec152d2455634049d46`. Changes dated 17 December 2026 include the visual identity, navigation and screens, Android integrations, playback gestures, captions, public catalog access, local preferences, direct playback and tests. The original project's download links, installer and release feed are disconnected. The static page in `website/` provides local user instructions.

JFlix is provided under the GNU General Public License version 3, without warranty. See [LICENSE](LICENSE) for the full license. Preserve copyright and license notices and make corresponding source available with distributed binaries. See **My JFlix → About JFlix** for the license and package acknowledgements. Third-party libraries, fonts, catalog data, provider content and trademarks remain subject to their respective terms.

## Optional playback smoke test

On Linux with FFmpeg, Python 3 and libmpv installed, run `python3 tool/media_fixture.py` and leave it running. In another terminal run `flutter test tool/native_media_test.dart`. If libmpv is outside the default library path, set `LIBMPV_PATH` to its absolute path and include its dependencies on `LD_LIBRARY_PATH`. This test checks video dimensions, audio track metadata, sidecar captions, rate, seeking and pause/resume with headless outputs.

For an Android test, connect a test device using ADB and run `adb reverse tcp:8989 tcp:8989`. In JFlix choose **Open link**, enter `http://127.0.0.1:8989/v.mp4` and `http://127.0.0.1:8989/t.srt`, then choose **Play**. After testing, run `adb reverse --remove tcp:8989` and stop the fixture server.
