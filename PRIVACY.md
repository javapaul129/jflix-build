# JFlix Privacy

JFlix is an open-source Android media player and catalog browser. This document describes the JFlix core in this repository. Third-party addons, extensions, catalogs, and media providers have their own privacy practices.

## Analytics and advertising

The JFlix core contains no analytics, advertising, attribution, or crash-reporting SDK. JFlix does not operate a JFlix account system for direct-link playback and does not sell personal data. Because there is no JFlix analytics collection to disable, there is no analytics opt-out toggle.

This does not mean the app is offline. JFlix contacts network services to provide catalogs, artwork, subtitles, updates where configured, addons, and playback. Those services can ordinarily see your IP address, request time, user agent, and the specific catalog, title, addon, subtitle, or media request sent to them.

## Data stored on the device

Depending on the features you use, JFlix may store locally:

- playback, subtitle, language, and interface preferences;
- watch progress and local lists;
- installed addon/repository configuration and downloaded CloudStream extension files;
- a TMDB API key or session data you choose to provide, protected using Android platform facilities where implemented.

Android backup is disabled in the app manifest (`allowBackup=false`). Uninstalling JFlix removes its app-private data, subject to Android and device-vendor behavior.

## Network services

JFlix core may contact services such as Cinemeta, TMDB (only with a user/build-supplied key or account flow), AniList, image CDNs, GitHub or a configured release feed, and the direct media/subtitle URLs you open. Collection and poster artwork may load from third-party image hosts referenced by catalog data.

Stremio addons are external servers. They can see requests JFlix sends to them. CloudStream extensions are third-party code running inside JFlix; after you install and enable one, it can make network requests and access JFlix app data with JFlix's Android permissions. JFlix does not audit every extension. Only install extensions and addons from publishers you trust, and remove or disable them if you no longer trust them.

## Permissions

The Android manifest requests Internet and network-state access. JFlix does not request contacts, SMS, call-log, precise-location, microphone, or camera permission in the core manifest. A third-party extension cannot gain a new Android permission by itself, but it can use permissions already granted to JFlix.

## Your choices

- Use direct links without installing addons or extensions.
- Decline the third-party safety notice to keep CloudStream extension code from being seeded, downloaded, or loaded.
- Disable or uninstall individual addons/extensions in JFlix.
- Do not provide a TMDB key/account if you do not want TMDB features.
- Clear JFlix app data or uninstall JFlix to remove local data.

## Contact

Privacy questions and corrections can be filed in the official repository: https://github.com/javapaul129/jflix-build/issues

Do not post passwords, API keys, private media links, or personal data in a public issue.
