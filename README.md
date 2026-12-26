# AppLaunch

AppLaunch takes a beginner from "my app works" to "my app is in the stores": icon, screenshots, signed builds, asset checks and listing forms for Google Play and the App Store. It runs in the browser, with no account or server.

Live site: https://pushparajmanickam.github.io/app-launch/

![The overview of a sample project: 10 checks left for Google Play, progress in four stages, the next three tasks and a preview of the listing](docs/overview.png)

## What it does

You answer three questions about your app. AppLaunch then counts what is still missing for each store and opens the right tool for each task.

| Logo studio | Screenshot studio |
| --- | --- |
| ![The logo studio with a flower symbol, the safe zone drawn over it and buttons for the launcher crops](docs/logo-studio.png) | ![The screenshot studio with three captioned screenshots and buttons for the store sizes](docs/screenshot-studio.png) |
| Shows your icon under each launcher's crop. Suggests background colors that make your logo stand out, and takes any other color. Exports the five icon files that the stores and Android need. | Puts a title, a caption and colors around your captures. Suggests colors from your logo, shows their contrast, and lets you move the texts and the device. Exports PNG files at exactly 1080 × 1920, 1320 × 2868 or 2064 × 2752 pixels. |

| Validator | Release guide |
| --- | --- |
| ![The validator with a table of assets, what was found and whether each one passed](docs/validator.png) | ![The release guide with the step "Create an upload key" open and a command to copy](docs/release-guide.png) |
| Checks images and texts against the limits of both stores and says how to fix each problem. | Leads from the version number to the first testers. Commands and values are ready to copy, with your app's name and ID filled in. Passwords stay placeholders. |

| Publishing checklist | On a phone |
| --- | --- |
| ![The publishing checklist with fields for the listing texts and boxes to tick](docs/checklist.png) | ![The landing page, the overview and the screenshot studio on a phone](docs/phone.png) |
| Lists the texts and forms that each store asks for, and counts the characters as you type. | Every page fits screens from 360 to 1440 pixels wide. |

Keep as many projects as you like. **All projects** in the menu opens, adds and deletes them. AppLaunch does not upload to the stores or build your app.

## Your data stays in your browser

Your projects are in local storage and their pictures are in IndexedDB, so a refresh loses nothing. **Delete project** on the overview removes both for that project. There is no backend, login or analytics.

The page loads nothing from other servers, with one exception. For text that the bundled fonts cannot show, such as Tamil or emoji, Flutter fetches a Noto font from Google Fonts.

## Accessibility

Every page works with the keyboard alone, names its controls for screen readers and shows where the focus is. Text can grow to 200%, controls are at least 44 pixels high, and scrolling animations stop when the system asks for less motion. The tests in `test/core/` check most of this on every page.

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

- `lib/core/`: theme, router, browser storage and shared widgets. Every colour and radius of the app itself is in `lib/core/theme/app_theme.dart`. `lib/core/colours.dart` finds the colours of a logo and suggests others with enough contrast. Every store limit is in `lib/core/store_limits.dart`, with a link to its official source.
- `lib/core/images/`: draws and writes the exported PNG files. Flutter always adds an alpha channel, which the App Store rejects, so this writes its own.
- `lib/features/<feature>/`: one folder per feature.
- `web/flutter_bootstrap.js`: starts the app with the CanvasKit copy from the build instead of the one on Google's server.
- `test/`: the export tests decode every PNG with `package:image` and check its exact size.
- `docs/`: the pictures in this file.
- `assets/fonts/`: Gabarito, Albert Sans and Fira Code, each with its SIL Open Font License.

`package:archive` makes the ZIP files, and `package:web` reaches file pickers, downloads and IndexedDB.

## Deployment

`.github/workflows/ci-cd.yml` checks every pull request to `main`. Merging one runs the same checks again and then deploys that build. If a check fails, the live site stays as it is.

Set these up once, by hand:

1. **Settings > Pages > Source:** choose **GitHub Actions**.
2. **Settings > Rules > Rulesets > New branch ruleset:** set it to **Active** and target the default branch. Turn on **Require a pull request before merging** (0 approvals if you work alone) and **Require status checks to pass**, then add `check`. Leave the bypass list empty. Without this, a direct push to `main` also deploys.

GitHub offers `check` in the list only after it has run once, so open the first pull request before step 2.

## Licence

MIT. See [LICENSE](LICENSE).
