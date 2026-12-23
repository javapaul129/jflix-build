# JFlix Security Policy

## Official source

The official JFlix source repository is https://github.com/javapaul129/jflix-build and the Android application ID is `app.jflix.client`. Other apps or websites named JFlix are not this project unless they clearly link to this repository. Download APKs only from official GitHub Releases and verify SHA-256 checksums when a release provides them.

## Supported versions

Security fixes are made on `main`. Only the latest published release is supported. The published v2.0.1 APK predates fixes now on `main`; use a newer official release when available or build from source.

## Reporting a vulnerability

Please report suspected vulnerabilities through GitHub Issues in the official repository, or use GitHub private vulnerability reporting if it is enabled for the repository. Include:

- JFlix version or commit;
- Android version and device model;
- steps to reproduce;
- expected and actual behavior;
- whether a third-party addon or CloudStream extension was installed;
- logs or screenshots with secrets and private links removed.

Do not include passwords, API keys, signing keys, private media URLs, or personal data. Do not test against accounts, servers, or media you do not own or have permission to test.

## Extension trust model

CloudStream `.cs3` extensions are executable third-party code. They run inside the JFlix process through Android class loading, with JFlix's permissions and access to JFlix app data. They are not sandboxed. JFlix requires explicit acceptance of the third-party safety notice before curated extension code is seeded, downloaded, or loaded, and extension downloads must use HTTPS. A checksum is verified when the repository provides one, but a matching checksum only proves the file matches the repository metadata; it does not prove the publisher is trustworthy or that the code is safe.

Stremio addons are external services. They can observe requests sent to them and return broken or mislabeled catalog/stream data.

## Secrets

No TMDB API key, signing key, or private credential should be committed to this repository. Builders must supply their own TMDB key if they want TMDB features. If a secret is committed, rotate or revoke it; deleting it from the latest commit does not remove it from Git history or published APKs.

## Known limitations

- JFlix cannot prove that a third-party stream's contents match its label.
- Provider links can break, expire, or be mislabeled.
- Android cleartext HTTP is enabled for user/provider media compatibility, including local media servers. Prefer HTTPS; HTTP traffic can be observed or modified on the network.
- Community stars, reviews, and independent audits cannot be guaranteed by the project.
