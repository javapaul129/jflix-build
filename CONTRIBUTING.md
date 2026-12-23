# Contributing to JFlix

JFlix is free and open-source software under GNU GPL v3.0. Contributions should keep the app buildable from public source without private servers, private credentials, or closed components.

## Development setup

Follow the toolchain and commands in `README.md`. In short:

```sh
git clone https://github.com/javapaul129/jflix-build.git
cd jflix-build
flutter pub get
dart analyze lib test
flutter test --concurrency=2
```

Do not commit API keys, signing keys, `key.properties`, generated `.cs3` bundles, APKs, or personal data.

## Pull requests

- Explain the user-visible change and any privacy/security effect.
- Add or update tests for behavior changes.
- Keep third-party extension code opt-in; do not silently download or execute new code.
- Do not add analytics, advertising, or crash-reporting SDKs without explicit maintainer approval and a privacy update.
- Document new network services in `PRIVACY.md` and new third-party components in `THIRD_PARTY_NOTICES.md`.
- Preserve GPL and third-party license notices.

## Bug reports

Include JFlix version/commit, Android version, device, steps to reproduce, expected/actual behavior, and the provider/addon involved in wrong-title or broken-stream reports. Remove secrets and private links before posting.
