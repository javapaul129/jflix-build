# Third-Party Notices

JFlix core is licensed under GNU GPL v3.0. See `LICENSE`.

JFlix is a modified distribution of OpenFlix v1.1.1 by Husnain-code-byte and contributors, as described in `README.md`. Original copyright and license notices must be preserved.

## Runtime and build dependencies

JFlix uses Flutter, Dart, Android/Kotlin libraries, media_kit/libmpv components, CloudStream library APIs, NiceHttp, Jackson, Gson, OkHttp-related components, and the Dart packages listed in `pubspec.yaml`/`pubspec.lock`. Those components remain under their respective licenses. Flutter's in-app license page (`My JFlix -> About JFlix -> Open-source notices`) and the package lockfiles are the starting point for dependency notices. Bundled fonts and artwork remain subject to their respective licenses and terms.

## Catalogs and services

Cinemeta, TMDB, AniList, image hosts, GitHub, and other network services are separate services with their own terms and privacy policies. JFlix is not endorsed or certified by TMDB. Catalog metadata and artwork are not licensed to users under JFlix's GPL license merely because JFlix displays them.

## Addons and CloudStream extensions

Stremio addons are external services. CloudStream `.cs3` extensions are third-party executable code from their publishers. They are not part of JFlix core, are not automatically covered by JFlix's GPL license, and are not audited by JFlix. Curated repository entries are optional and require explicit user consent before extension code is seeded, downloaded, or loaded. Review each publisher's source, license, and privacy practices before installing.

The optional `tool/bundle_default_repos.py` downloads generated `.cs3` archives. Its output is not JFlix source code and must not be represented as such.
