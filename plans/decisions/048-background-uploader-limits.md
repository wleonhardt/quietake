# 048 The Android background uploader follows the app's size limits

Status: accepted as the default 2026-12-24 (pre-rebuild review, findings P1 and P2 in
`plans/review-fixes.md`; no owner question was open). Built.

## Problem

Review item R91 raised the linked limits of the app (library index 8 MiB, 40,000 captures a
restore accepts) in `lib/limits.dart` and in the recovery tool. The Android background
uploader (`BackgroundTransfer.kt`, `BackgroundUploads.kt`) kept its own older numbers:

- It refused a library index over 4 MiB, locally and on the server. A vault whose index is
  between 4 and 8 MiB (roughly 22,000 captures and up) therefore never uploaded in the
  background: every pass ended in the "reconcile" state.
- It stored the connection details, which carry the capture-to-server name pairs of
  decision 026, in a file of at most 64 KiB and accepted at most 20,000 pairs. The app sends
  up to 20,000 waiting captures and 20,000 deleted ones, at about 80 bytes a pair. After
  roughly 800 pairs the save failed, the app ignored that failure by design, and the
  uploader kept running on its last saved details.

Neither fault loses data. Both stop background upload for a large or long-used vault without
any message; the foreground sync still does the work when the app is open.

## Decision

- The uploader accepts a library index of up to 16 MiB, twice the app's limit, the same rule
  the recovery tool uses (`MAX_CATALOG_BYTES`).
- It accepts up to 40,000 name pairs (`MAX_REMOTE_NAMES`, `maxBackgroundNames` in
  `lib/limits.dart`) and its connection file may be up to 8 MiB (`MAX_CONNECTION_BYTES`).
- `test/limits_test.dart` compares the Kotlin numbers with `lib/limits.dart`, as it already
  does for the recovery tool, so the next change of a limit fails a test until all three move.

## What does not change

- Nothing on the server and no file format. The connection file is private to the app,
  encrypted with an Android Keystore key as before, and only its allowed size grows.
- Every other check of the uploader: ownership of the server index, the keyfile identity,
  staged uploads, no overwrite of a capture, deletion only from local markers.

## Limits

- The connection file is encrypted in one piece. At the largest size that is a few megabytes
  through the Keystore on each save; the receipts file next to it already does the same with
  up to 32 MiB. Not measured on a phone.
- A real vault of that size was not run. The index case has a JVM test with a synthetic file;
  the name-pair case is checked by the arithmetic in `test/limits_test.dart`, because the
  Keystore does not exist in a JVM test.
