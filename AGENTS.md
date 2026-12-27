# Working on the fitness app

Read [the task guide](docs/pstack/phase-map.md) and the relevant bundled skills before editing. Use the existing Flutter services and preserve stored settings, database IDs, bundle IDs and backup formats. Keep signing files, personal logs, tokens and deployment copies out of Git.

Run `node tools/verify/vendor.mjs`, `flutter analyze --no-pub` and `flutter test --no-pub` before release. Check an iOS simulator build for visible UI and navigation changes. Record what you exercised and what remains untested. Fix failing checks without weakening them. Publish only when explicitly requested.
