# Quietake agent operations

Read README.md and plans/next-up.md first. User instructions take priority, then
this file, then accepted records in plans/decisions/.

## Non-negotiable rules

- Follow [scoped validation and work budgets](plans/development-process.md).
  App changes require `dart format .` to change nothing, clean `flutter analyze`
  and passing `flutter test`. `tool/check.sh` runs these and the recovery,
  interoperability and tooling checks together; name test files to run only those.
  Unrelated prose/website/tooling changes require their applicable checks.
  Reuse unchanged scoped evidence with its original source identity.
- Serialize Flutter commands within a checkout.
- Initialize automatic integration files with `initializeIntegrationBinding()`
  from `test_support/integration_binding.dart`. Use the guarded runner's focused
  file selection and deadlines described in plans/development-process.md. Resume
  lifecycle before awaiting frames; do not hide hangs by increasing timeouts.
- Run `cd recover && gofmt -l . && go vet ./... && go test ./...` for recovery changes.
- Run `dart run tool/check_interop.dart` for crypto or recovery changes.
- Run `tool/e2e.sh android` and `tool/e2e.sh ios` for app UI or vault changes.
- Test only synthetic development data. Never install over, clear, or uninstall
  release or legacy application IDs. Use guarded device runners; phone, NAS and
  Cast receiver operations require explicit authorization.
- Keep plaintext within private app storage except explicit sharing and active
  Cast streams. Preserve pending captures until encrypted publication succeeds.
- Keep keys in SecureKey and dispose them. Never log keys or credentials.
- Preserve frozen vectors and the v1 container contract.
- Backup must authenticate ownership and never infer deletion from absence.
- Maintain stable widget keys and behavior-based tests.
- Check plans/decisions/ before structural changes. Project knowledge belongs
  in plans/, not agent memory.
- Never read or publish secrets, signing files, private media, or local build output.

## Before done

Run relevant checks, record limitations, update plans/next-up.md, review the diff,
and commit a small verified change with its purpose. A source test is not proof of
physical device behavior or store readiness.

## Context recovery and layout

Read README.md, plans/next-up.md and relevant docs before resuming work.
`lib/` contains Flutter code; `android/` and `ios/` contain native bridges.
`test/` and `integration_test/` contain host and synthetic device tests.
`recover/` contains the independent Go CLI. `tool/` contains guarded runners.
`docs/` defines formats. `website/` is a buildless GitHub Pages site.
`plans/` holds public project plans only.
