# Architecture

AppLaunch is a Flutter Web app with no backend. Code is grouped by feature.

```
lib/
  main.dart               start-up and dependency overrides
  app.dart                MaterialApp, themes, router
  core/
    constants/            store limits and export sizes
    routing/              go_router routes and page transitions
    services/             storage, project state, readiness, files, rendering
    theme/                colours, type, light and dark themes
    utils/                form validators and ID suggestions
  features/
    landing/              public home page with the live icon demo
    onboarding/           create and edit a project
    dashboard/            project list and release readiness
    branding/             icon studio, painter and exporter
    screenshot_studio/    store image composer and exporter
    asset_validator/      image header checks
    android_release/      Android tasks and page
    ios_release/          iOS tasks and page
    store_publishing/     listing editor, checklists, fastlane export
    ai_assistant/         offline answers (demo)
  shared/
    models/               project, icon, listing, release task
    widgets/              navigation shell, checklist, common controls
```

## State

State uses Riverpod notifiers.

- `projectsProvider` owns every project. Pages call `add`, `edit`, `setTask` or
  `delete`; each creates a new immutable list and saves it.
- `ProjectRepository` is the only code that reads or writes stored projects. If
  stored data cannot be read, it is copied to a backup key before anything
  overwrites it. A failed save shows a banner.
- Readiness is always derived from the project, never stored. Tasks with an
  `auto` check cannot be ticked by hand.
- Studio pictures and validator results live in memory only.

## One painter for preview and export

`paintIcon` and `paintShot` draw to any canvas at any size. The preview and the
exported file call the same function, so they match. `export_test.dart` runs
the exports through the validator, so the studios cannot drift from the rules.

## Boundaries

`FileService` is the only code that opens file dialogs or downloads.
Tests replace it and `preferencesProvider`.

## Adding things

- **A checklist task:** add a `ReleaseTask` with a new, permanent ID to a
  catalog. It appears on the page and in readiness.
- **An export size:** add a `StoreSize`. Prefix its ID with `play` for Google
  Play. Add it to `export_test.dart`.
- **A real AI assistant:** replace `answerQuestion` with a call to your own
  server. Do not put a model API key in this app: anyone can read web code.
