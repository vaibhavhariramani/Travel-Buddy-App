# Contributing to Travel Buddy

Thanks for helping make Travel Buddy better! 🎉

## Quick start

1. Fork the repo and create a branch: `git checkout -b feature/my-idea`
2. Install [Flutter 3.50+](https://docs.flutter.dev/get-started/install) and run `flutter pub get`
3. Make your change and run the checks:
   ```bash
   dart format lib test
   flutter analyze
   flutter test
   ```
4. Open a pull request describing **what** changed and **why**. Add screenshots for UI changes.

## Guidelines

- Keep the app **offline-first and private**: no analytics, ads or required accounts.
- Business logic (like splitting money) belongs in `lib/models` or `lib/state` and needs unit tests.
- New screens should look good in light and dark mode and on phone and desktop widths.
- Never commit secrets: keystores, `key.properties`, Firebase config files or API keys.
- One feature or fix per pull request keeps reviews quick.

## Reporting bugs and ideas

Use the [issue templates](https://github.com/vaibhavhariramani/Travel-Buddy-App/issues/new/choose). For security problems, follow [SECURITY.md](SECURITY.md) instead of opening a public issue.

## Releasing (maintainers)

1. Bump `version:` in `pubspec.yaml` and add an entry to `CHANGELOG.md`.
2. Tag and push: `git tag v1.1.0 && git push origin v1.1.0`.
3. The **Release** workflow builds Android, web, Linux and Windows and publishes a GitHub Release; **Container image** pushes `ghcr.io/vaibhavhariramani/travel-buddy`.
