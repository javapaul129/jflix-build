<img alt="JFlix" src="assets/jflix.svg" width="200">

# JFlix for Android

**Version 2.0.1 (5)** · Android application ID `app.jflix.client`

Design and development of the JFlix edition by [John Paul T. Camerino](https://www.facebook.com/johnpaul.camerino).

## Open source

JFlix is free and open-source software licensed under the **GNU General Public License v3.0** ([LICENSE](LICENSE)). This repository contains the JFlix Flutter/Android source, build configuration, tests, and build instructions. You may inspect, build, modify, and redistribute it under GPL-3.0.

The official source repository is **https://github.com/javapaul129/jflix-build**. Other apps or websites using the name “JFlix” are not this project unless they link to this repository and the same Android application ID, `app.jflix.client`. Reviews, prices, subscriptions, or support claims for unrelated JFlix apps do not describe this open-source project.

Third-party CloudStream extensions and Stremio addons are **not part of JFlix core** and are not covered by JFlix's GPL license merely because JFlix can load or contact them. They remain subject to their publishers' licenses and terms. See [PRIVACY.md](PRIVACY.md), [SECURITY.md](SECURITY.md), and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Download

Download the latest Android APK only from the [official JFlix Releases](https://github.com/javapaul129/jflix-build/releases). The arm64 APK is recommended for most modern Android phones. When a release provides a SHA-256 checksum file, verify the APK before installing it. Do not install JFlix APKs from unrelated JFlix websites or app stores claiming to be this project.

> The currently published v2.0.1 APK predates the consent, privacy, and secret-removal fixes on `main`. A new release is required before those fixes are in a downloadable APK.

## Features

### Movies, TV, and catalog browsing
- Browse public movie and TV metadata through Cinemeta.
- Connect a TMDB account for TMDB-powered catalog features.
- View titles, artwork, descriptions, and episode information where available from the selected catalog or provider.

### Providers and addons
- Eight curated CloudStream repository entries are listed for optional installation: Megix, CNC, Phisher, Cinephile, Reflex, Raghav, AllForU, and CloudStream Providers.
- A fresh install starts with zero pre-installed CloudStream providers. JFlix does not seed, download, or load curated extension code until the user accepts the third-party safety notice.
- Add and manage trusted Stremio addons.
- Fast stream scanning with higher foreground concurrency, provider deduplication, healthy-provider prioritization, tighter timeouts, and resumable scan sessions.
- Only use media, addons, and providers you are authorized to access. CloudStream extensions are third-party code running inside the JFlix process with JFlix's app permissions and access to JFlix app data. They are **not sandboxed**, and JFlix does not audit every extension. Review publishers before installing any repository.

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
- The JFlix core contains no analytics, advertising, or crash-reporting SDK. There is therefore no JFlix analytics opt-out toggle; see [PRIVACY.md](PRIVACY.md) for the network services the app contacts and what third-party addons can see.
- TMDB account connection is optional. No TMDB API key is bundled; use your own key in the app or inject your own at build time.

## What is new in JFlix 2.0.1

- Improved volume booster using native playback volume up to 300%, designed to prevent the refresh and audio-loss issue from the earlier booster.
- Faster first stream scan through improved provider concurrency, deduplication, prioritization, timeout handling, and more responsive scan updates.
- Curated CloudStream repositories were bundled in the v2.0.1 release. Current `main` changes this to explicit opt-in before extension code is seeded, downloaded, or loaded.
- Improved handling of resumable stream scans and HLS runtime checks to reduce false-positive stream drops.

## Start watching

Open **Home → Open link** and enter a direct video URL. For external captions, enter a second URL pointing to an SRT or WebVTT file. Use HTTPS for private links. JFlix accepts HTTP for local media servers. Opening the same video URL again lets the player look up your saved position using a hash of the URL.

Browse public film and TV metadata with Cinemeta. Open **My JFlix → Addons** to review the third-party safety notice and optionally install curated CloudStream repositories or trusted Stremio addons. CloudStream extensions run third-party code inside JFlix and are not sandboxed. Review the publisher before installing. Only use media and providers you are authorized to access.

For TMDB account features, choose **Connect TMDB** and provide your own TMDB v3 API key when prompted. JFlix does not bundle a TMDB key. Builders may inject their own key with `--dart-define=TMDB_API_KEY=...`; compiled values can be extracted from APKs, so do not distribute a private key. This product uses the TMDB API but is not endorsed or certified by TMDB.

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

Clone the official source and run these commands from the repository root:

```sh
git clone https://github.com/javapaul129/jflix-build.git
cd jflix-build
flutter doctor -v
flutter pub get
dart analyze lib test
flutter test --concurrency=2
flutter build apk --release --target-platform android-arm,android-arm64,android-x64
```

A normal source build does **not** need a private JFlix server, account, signing key, or bundled TMDB key. Without a user-supplied TMDB key, TMDB-specific features are unavailable and public catalog fallbacks are used where implemented.

`tool/bundle_default_repos.py` is optional and is not required to build JFlix. It downloads executable third-party `.cs3` archives from external repositories. Only run it if you understand and accept that trust decision, have reviewed those publishers, and comply with their licenses. The resulting `assets/default_cs3/default_repos.zip` is generated output and is not JFlix source code.

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. For a test build without a signing configuration, Gradle uses the Android debug signing key. To publish updates, create a private signing key you control and keep a secure backup. Configure `android/key.properties` with `storeFile` (absolute path), `storePassword`, `keyAlias` and `keyPassword` before building. Do not distribute the properties file or private key. All upgrades must use the same application ID and signing certificate. A build using a different certificate requires uninstalling the existing JFlix build, which removes local data.

The optional build flag `--dart-define=TMDB_API_KEY=...` overrides the built-in default catalog key at compile time. Compiled values can be extracted from APKs.

## Source and notices

This is a modified distribution of OpenFlix v1.1.1 by Husnain-code-byte and contributors, revision `f3c9926186d831ec87b73ec152d2455634049d46`. Changes dated 17 December 2026 include the visual identity, navigation and screens, Android integrations, playback gestures, captions, public catalog access, local preferences, direct playback and tests. The original project's download links, installer and release feed are disconnected. The static page in `website/` provides local user instructions.

JFlix is provided under the GNU General Public License version 3, without warranty. See [LICENSE](LICENSE) for the full license. Preserve copyright and license notices and make corresponding source available with distributed binaries. See **My JFlix → About JFlix** for the source link, license, privacy/security links, and package acknowledgements. Third-party libraries, fonts, catalog data, extensions, provider content, and trademarks remain subject to their respective terms; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Reliability and wrong-title reports

JFlix core does not host media. Catalogs, addons, extensions, and providers are third-party systems, so links can break, disappear, be low quality, or be mislabeled. JFlix checks provider search results and the loaded title/year before presenting CloudStream streams, but no client-side check can prove that a third-party file's actual contents match its label.

If a title plays the wrong work, report it in [GitHub Issues](https://github.com/javapaul129/jflix-build/issues) with the requested title/year, provider/addon name, stream label, JFlix version, and what actually played. Do not include passwords, API keys, private links, or personal data.

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md) for development contributions and [SECURITY.md](SECURITY.md) for vulnerability reporting. Stars, reviews, and community audits cannot be created by code; trust should be based on the public source, reproducible build instructions, release provenance, checksums when provided, and independent review.

## Optional playback smoke test

On Linux with FFmpeg, Python 3 and libmpv installed, run `python3 tool/media_fixture.py` and leave it running. In another terminal run `flutter test tool/native_media_test.dart`. If libmpv is outside the default library path, set `LIBMPV_PATH` to its absolute path and include its dependencies on `LD_LIBRARY_PATH`. This test checks video dimensions, audio track metadata, sidecar captions, rate, seeking and pause/resume with headless outputs.

For an Android test, connect a test device using ADB and run `adb reverse tcp:8989 tcp:8989`. In JFlix choose **Open link**, enter `http://127.0.0.1:8989/v.mp4` and `http://127.0.0.1:8989/t.srt`, then choose **Play**. After testing, run `adb reverse --remove tcp:8989` and stop the fixture server.
