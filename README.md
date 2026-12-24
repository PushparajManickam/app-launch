# AppLaunch

An all-in-one beginner-friendly platform to prepare, brand, build, validate,
and publish Android and iOS mobile applications.

**Live site: https://pushparajmanickam.github.io/app-launch/**

![Landing page](docs/screenshots/landing.jpg)

## What it does

| Tool | What you get |
| --- | --- |
| Onboarding | A project with suggested, validated app IDs, for Flutter, React Native or native apps |
| Release readiness | Tasks left for each store, progress by phase, and what to do next |
| Android and iOS release | Ordered steps with commands and config files filled in for your app |
| Icon studio | A zip with Android adaptive and legacy icons, the iOS icon set and store icons |
| Screenshot studio | Captioned store images at exact pixel sizes, without an alpha channel |
| Asset validator | Size, shape, format, transparency and file size checks, with fixes |
| Store publishing | A listing editor with live limits, store checklists and a fastlane export |
| Assistant | Built-in answers matched by keyword. **Demo: not connected to an AI model** |

![Release readiness](docs/screenshots/readiness.jpg)
![Icon studio](docs/screenshots/icon-studio.jpg)
![Screenshot studio](docs/screenshots/screenshot-studio.jpg)

<img src="docs/screenshots/mobile.jpg" alt="Release readiness on a phone" width="280">

## Good to know

- Everything runs in the browser. There is no backend, account or upload.
- Projects are saved in the browser's local storage. Clearing site data removes
  them, and they do not sync. Pictures in the Screenshot studio last until the
  tab closes.
- AppLaunch does not upload to the stores. That needs your own developer
  accounts, so you finish in Play Console and App Store Connect.
- Never enter signing passwords. AppLaunch has no field for them.
- Store rules change. [docs/STORE_RULES.md](docs/STORE_RULES.md) lists the
  source and check date of every limit used.

## Run it locally

You need Flutter 3.50.2 or later on the stable channel, and Chrome.

```
git clone https://github.com/PushparajManickam/app-launch.git
cd app-launch
flutter pub get
flutter run -d chrome
```

## Check and build

```
flutter analyze
flutter test
flutter build web --release
```

`integration_test/` runs the main flow in a real browser and needs a
ChromeDriver on port 4444 plus a `flutter drive` driver file.

## Deploy

Every push to `main` runs the checks and publishes to GitHub Pages through
[deploy.yml](.github/workflows/deploy.yml). If you fork under another name,
change `--base-href` to `/your-repo-name/`.

## More

- [Architecture](docs/ARCHITECTURE.md)
- [Contributing](CONTRIBUTING.md)
- [MIT License](LICENSE)

Not affiliated with Google or Apple.
