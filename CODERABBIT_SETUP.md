# CodeRabbit setup and daily use

Official docs: <https://docs.coderabbit.ai>. Plan details below were checked in December 2026.

## 1. One-time setup

### Connect GitHub (needs your browser approval)

1. Open <https://app.coderabbit.ai/login> and choose **Login with GitHub**.
2. Pick your account or organization, then **Install & Authorize**.
3. Choose **Only select repositories** and tick the ones you want, or **All repositories** to
   include every future one automatically.

Change the selection later at <https://github.com/settings/installations>.

Permissions the app requests, per the CodeRabbit docs:

| Access | Scope |
|---|---|
| Read | Actions, discussions, members, metadata, merge queues |
| Read and write | Checks, code, commit statuses, issues, pull requests, workflows |

Never paste a password or token into a repository, a pull request or a chat.

### Install the CLI (Windows, optional)

```powershell
irm https://cli.coderabbit.ai/install.ps1 | iex
```

```powershell
coderabbit auth login
```

```powershell
coderabbit doctor
```

### Install the VS Code extension (optional)

Search the Extensions view for **CodeRabbit** and check the ID is `coderabbit.coderabbit-vscode`.

## 2. Add it to a Flutter project

From the project root, on a new branch, copy the template. This command skips any file that already exists:

```powershell
robocopy "C:\path\to\coderabbit-flutter-template" . /E /XC /XN /XO
```

Robocopy exit codes 0 to 7 mean success. If the project already had one of these files, merge the
parts you want by hand. Commit, push and open a pull request.

A pull request from a trusted branch in the same repository uses the `.coderabbit.yaml` on that
branch by default. A pull request from a fork uses the one on the base branch.

### Or configure every repository at once

Create a repository named exactly `coderabbit` in your account, put `.coderabbit.yaml` at its root on the
default branch, and give the CodeRabbit app access to it. Every connected repository
without its own `.coderabbit.yaml` then uses it. A project's own file replaces the central one
unless it sets `inheritance: true`.

The central file does not share `CODE_REVIEW_GUIDELINES.md` or the pull request template; copy those per project.

## 3. Daily workflow

1. Create a branch: `git switch -c feat/my-change`
2. Before pushing, run `dart format .`, `flutter analyze` and `flutter test`.
3. Optional local review of committed and uncommitted changes: `coderabbit review`
4. Push and open a pull request. CodeRabbit reviews it automatically; drafts and titles containing `WIP` are skipped.
5. Fix critical and major findings first. Reply to a finding if it is wrong.
6. Push the fixes. CodeRabbit reviews the new changes.
7. Merge when CI passes, important findings are resolved and a human is satisfied.

Warnings from CodeRabbit do not block merging. To enforce checks, use GitHub branch protection.

### Pull request commands

Post one per comment:

| Command | Effect |
|---|---|
| `@coderabbitai review` | Review new changes now |
| `@coderabbitai full review` | Review everything again |
| `@coderabbitai pause` / `@coderabbitai resume` | Stop or restart automatic reviews |
| `@coderabbitai resolve` | Resolve all CodeRabbit threads |
| `@coderabbitai configuration` | Show the settings in use |
| `@coderabbitai help` | List all commands |

## 4. Limits to know

- Free plan: pull request reviews on private repositories are summaries only.
- Public repositories get fuller reviews free, with hourly limits. Those with fewer than 10 stars may need a manual `@coderabbitai review`.
- Automatic reviews pause after 5 reviewed pushes on one pull request. Use `resume`, or change `auto_pause_after_reviewed_commits`.
- CodeRabbit has no Dart analyzer. Keep `flutter analyze` and `flutter test` in CI.
- Reviewed code is sent to CodeRabbit's service. Get the owner's consent before connecting a client's repository.

## 5. Troubleshooting

| Problem | Check |
|---|---|
| No review appears | The app has access to the repository; the PR is not a draft; its base is the default branch, `develop` or `release/*` |
| Reviews stopped | Comment `@coderabbitai resume`; look for a "Review rate limited" check |
| Settings ignored | The file is at the repository root and named `.coderabbit.yaml`; comment `@coderabbitai configuration` |
| CLI fails | `coderabbit doctor`, then `coderabbit auth status` |
