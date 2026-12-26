# Code review guidelines (Flutter/Dart)

For human reviewers and CodeRabbit, which reads this file as review criteria. The detailed
per-file rules live in `.coderabbit.yaml`; this file defines what matters most.

## Severity

| Level | Meaning | Examples | Action |
|---|---|---|---|
| Critical | Security hole, data loss, crash in normal use | Committed secret, token in a log, destructive migration | Fix before merge |
| Major | Wrong behaviour, leak, serious slowdown | Undisposed controller, `setState` after dispose, swallowed error | Fix before merge |
| Minor | Maintainability or limited impact | Broad rebuild scope, missing edge-case test | Fix now or open an issue |
| Trivial | Taste | Naming preference | Optional |

## Principles

- Follow the project's existing architecture, state management and router. Migrations get their own PR.
- UI renders state. Business logic lives outside widgets; data access lives behind a repository where the project has one.
- Whoever creates a controller, subscription, timer or bloc disposes it.
- Errors are handled or propagated, never silently dropped. Users see a useful message and a way to retry.
- Secrets never ship in the app: anything in a client binary can be extracted. Authorization is enforced on the server.
- UI must work with screen readers, large text and small screens.
- Changed logic comes with tests for success, failure and edge cases.
- Do not request abstractions, options or dependencies the change does not need.

## Working with findings

- AI findings can be wrong. Verify each one; if it is incorrect, reply with the reason instead of changing working code.
- CodeRabbit supplements `flutter analyze`, tests and human review. It replaces none of them.
- If a real secret was committed, revoke it first. Deleting the line does not remove it from Git history.
