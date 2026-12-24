# 049 The iOS unsigned build job keeps its limit; a missing macOS runner is not ours to fix

Status: accepted as the default 2026-12-24 (no owner question was open). Nothing built.

## Problem

The CI job "iOS unsigned build" sometimes ends as cancelled, and the run then shows as failed
although both required jobs ("Source and unsigned bundle" and "Android integration") passed.
The question was whether the job's own limit (`timeout-minutes: 60`) is too short and should
be raised.

## Measurement

On 2026-12-24 the 66 most recent "iOS unsigned build" jobs (about 60 runs, 2026-12-16 to
2026-12-24) were read from the GitHub API with their created, started and completed times.

- 19 jobs ended cancelled. Each one was cancelled 900 to 901 seconds after it was created and
  never started a step. GitHub's annotation on them reads "The job was not acquired by Runner
  of type hosted even after multiple attempts", with the notice "Due to capacity constraints,
  jobs targeting macOS arm64 runners may experience longer queue times."
- By day: 1 on 2026-12-16, 3 on 2026-12-23, 15 on 2026-12-24.
- The jobs that did start waited under 1 minute (21 jobs), about 5 minutes (10 or more),
  about 10 minutes (9 or more), and at most about 12 minutes.
- No job reached the workflow's 60 minute limit. A started job builds in a few minutes.

So the cancellation is GitHub's own cut-off: a job that no hosted runner takes within 15
minutes is cancelled by GitHub. `timeout-minutes` counts from the moment the job starts on a
runner, so it plays no part while the job is still waiting, and raising it changes nothing.

## Decision

- The job stays as it is: `runs-on: macos-latest`, `timeout-minutes: 60`, not a required
  check.
- A cancelled "iOS unsigned build" with the annotation above is a documented infrastructure
  failure. Under `plans/development-process.md` it gets one unchanged re-run; if that is also
  cancelled for the same reason, the commit is accepted on the two required jobs plus the
  local `tool/e2e.sh ios` run, and the plan entry says so with the run number.
- The two required jobs are not changed.

## Options not taken

- Raise `timeout-minutes`: no effect on the wait for a runner (see above).
- Run the job on an Intel macOS image or a pinned image: the image must carry the Xcode that
  matches the SDK the app targets (comment in `ci.yml`), and whether another image has a
  shorter wait is not measured.
- A self-hosted macOS runner: it would run pull request code on a private machine, and the
  repository is public.
- Remove the job: it is the only CI check that the iOS project still builds.

## Limits

- A run can still show as failed for this reason alone. The reader has to open the run to
  see that only the iOS job was cancelled.
- The 15 minute cut-off is observed, not taken from a published GitHub limit.
