# AppLaunch

AppLaunch takes a beginner from "my app works" to "my app is in the stores": icon, screenshots, signed builds, asset checks and listing forms for Google Play and the App Store. It runs in the browser, with no account or server.

Live site: https://pushparajmanickam.github.io/app-launch/

This version is being built in phases. Everything works except the screenshot studio, which is still a placeholder, so the dashboard cannot reach "ready" yet. One project and its symbol are saved in your browser.

## Run it locally

You need Flutter 3.50.4, the version pinned in `pubspec.yaml`. With [FVM](https://fvm.app), run `fvm use` once and put `fvm` in front of each command.

```sh
flutter pub get
flutter run -d chrome
```

Run these before you open a pull request. CI runs the same five:

```sh
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build web --release --base-href "/app-launch/"
```

In Git Bash on Windows, put `MSYS_NO_PATHCONV=1` before the build command, or the base path gets rewritten.

To upgrade Flutter, change the version in both `pubspec.yaml` and `.fvmrc`.

## Where things are

- `lib/core/`: theme, router, browser storage and shared widgets. Every colour and radius is in `lib/core/theme/app_theme.dart`. Every store limit is in `lib/core/store_limits.dart`, with a link to its official source.
- `lib/features/<feature>/`: one folder per feature.
- `package:image` writes the App Store icon without an alpha channel, which Flutter cannot do, `package:archive` makes the ZIP, and `package:web` reaches file pickers, downloads and IndexedDB.
- `assets/fonts/`: Gabarito, Albert Sans and Fira Code, each with its SIL Open Font License.

## Deployment

`.github/workflows/ci-cd.yml` checks every pull request to `main`. Merging one runs the same checks again and then deploys that build. If a check fails, the live site stays as it is.

Set these up once, by hand:

1. **Settings > Pages > Source:** choose **GitHub Actions**.
2. **Settings > Rules > Rulesets > New branch ruleset:** set it to **Active** and target the default branch. Turn on **Require a pull request before merging** (0 approvals if you work alone) and **Require status checks to pass**, then add `check`. Leave the bypass list empty. Without this, a direct push to `main` also deploys.

GitHub offers `check` in the list only after it has run once, so open the first pull request before step 2.

## Licence

MIT. See [LICENSE](LICENSE).
