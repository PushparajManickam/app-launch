# Contributing

1. Open an issue first for anything larger than a small fix.
2. Fork the repository and create a branch from `main`.
3. Before you open a pull request, run:

   ```
   dart format lib test integration_test
   flutter analyze
   flutter test
   ```

4. Describe what changed and how you checked it. Add screenshots for visual
   changes, in light and dark mode.

## Conventions

- Riverpod is the only state management. Shared state changes go through
  `ProjectsNotifier`.
- Checklist content lives in the two `*_catalog.dart` files. Task IDs are saved
  in people's projects, so never rename or reuse one.
- When you change a store limit, update `docs/STORE_RULES.md` with the official
  source and the date you checked it.
- Write interface text in plain sentence case, and say how to fix a problem.
- New logic needs a test. Layouts must pass the phone, tablet and desktop test.

## Never commit

API keys, passwords, `.env` files, `key.properties`, keystores, certificates or
provisioning profiles. If one slips in, revoke it: deleting the file does not
remove it from Git history.
