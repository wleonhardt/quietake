# Next up

## Goal

Keep advancing and solidifying features in small increments. Each one: pick the top open
item or a bug found by reading, prove it with a failing host test, fix it, run
`tool/check.sh` and the device test files the change touches, commit, and update this file.
Run the remaining device files once, at the end of the increment, on both platforms at the
same time.

## Queue

- Open: `capture_test` stopped once in CI on Android and the cause is unknown (`main` run
  52896579413, 2026-12-31). The photo was saved, then the app process was gone ten seconds later,
  before the video part finished: "did not complete", exit 79. The host showed no sign of running out
  of memory. The same file passed in every later run, but a real crash of the app is not ruled out.
  `tool/e2e.sh android` now prints the crash log and the exit reasons after a failed file, so a
  repeat should show the cause. Checks: the tooling test failed first, `tool/check.sh` passed, and a
  temporary test that aborted the app on the emulator ended with exit 79 and its crash in the output.
- Share and recovery increment of 2026-12-31, branch `claude/dev-loop-16`, on top of
  `claude/dev-loop-15`. Fixed, each with a test that failed first: one video over 512 MiB was packed
  into an encrypted share that no reader opens; `quietake-recover` exited with 0 for a folder without
  any Quietake file, also with `-check`. Checks: `tool/check.sh` passed with 981 host tests and the
  recovery tool tests. The sharing device file passed on the Android emulator and the iOS simulator.
  The other 28 device files then passed on both as well, so all 29 passed on this branch, which holds
  the increments of `claude/dev-loop-9` to `claude/dev-loop-16`. No physical phone was used. The new
  share message is in English only, like the other share errors. The portable backup, restore
  transaction and recovery words code was read and nothing was changed.
- Folder import increment of 2026-12-31, branch `claude/dev-loop-15`, on top of
  `claude/dev-loop-14`. Fixed, each with a check that failed first: photos in a folder with more than
  10,000 files of other types were skipped without a message, on both platforms; on Android every
  copy failed when the file provider uses document IDs without a file name. Checks:
  `tool/check.sh` passed with 980 host tests, the Android unit tests passed, and the import device
  file passed on the Android emulator and the iOS simulator. The iOS list was checked once by
  compiling the real function and running it on a folder of 10,100 other files; the repository has
  no automated test for it. No real folder picker and no physical phone was used, and the other 28
  device files were not run on this branch. The other native code was read and nothing was changed.
- Vault increment of 2026-12-31, branch `claude/dev-loop-14`, on top of `claude/dev-loop-13`.
  Fixed, each with a test that failed first: the wrong passcode lock of up to 15 minutes outlived a
  reset with the recovery key, so the new passcode was refused; one trash marker with invalid bytes
  made listing the whole library fail. Checks: `tool/check.sh` passed with 980 host tests. The lock,
  recovery identity and recently deleted device files passed on the Android emulator and the iOS
  simulator. The other 26 device files were not run on this branch, and no physical phone was used.
  The media server, session, container and pending crypto, metadata removal and redaction were read
  and nothing was changed.
- Viewer increment of 2026-12-31, branch `claude/dev-loop-13`, on top of `claude/dev-loop-12`.
  Fixed, each with a test that failed first: a slideshow kept the screen awake after a lock, so the
  lock screen never slept (decision 017 is corrected); capture details could not scroll, so many
  tags overflowed the dialog. Checks: `tool/check.sh` passed with 978 host tests. The viewer,
  viewer interaction and privacy device files passed on the Android emulator and the iOS simulator.
  The other 26 device files were not run on this branch, and no physical phone was used, so the
  screen going dark was not observed. The import code was read and nothing was changed.
- Camera increment of 2026-12-31, branch `claude/dev-loop-12`, on top of `claude/dev-loop-11`.
  Fixed, each with a test that failed first: a burst size changed in Settings did nothing until the
  app was restarted; opening the Library or Tags during a self timer countdown took the photo unseen
  or dropped it; the burst summary replaced the warning that tags were not applied. Checks:
  `tool/check.sh` passed with 976 host tests. The capture, capture failure and camera lifecycle
  device files passed on the Android emulator and the iOS simulator. The other 26 device files were
  not run on this branch, and no physical phone was used. `plans/development-process.md` now
  explains why a widget test can hang past its timeout.
- Setup secrets increment of 2026-12-30, branch `claude/dev-loop-11`, on top of
  `claude/dev-loop-10`. Fixed, with a test that failed first: the setup and forgotten passcode form
  kept a typed recovery key and passcode after the app was left. A restore interrupted that way now
  needs both typed again. Creating a vault still keeps the chosen passcode while the owner leaves the
  app to save the recovery key, which has its own test. Checks: `tool/check.sh` passed with 972 host
  tests. The lock, recovery identity, NAS recovery and startup device files passed on the Android
  emulator and the iOS simulator. The other 25 device files were not run on this branch, and no
  physical phone was used. The capture stores were reviewed and nothing was changed.
- Stale screen increment of 2026-12-30, branch `claude/dev-loop-10`, on top of
  `claude/dev-loop-9`. Fixed, each with a test that failed first: a capture restored through Tags or
  Settings stayed missing from the Library; tag counts and the Storage summary kept old numbers
  after Recently deleted closed; the keep deleted, burst size and video quality settings showed a
  choice that could not be saved. Checks: `tool/check.sh` passed with 970 host tests. The recently
  deleted, library, library layout, settings icon and appearance device files passed on the Android
  emulator and the iOS simulator. The other 24 device files were not run on this branch, and no
  physical phone was used.
- Lock and feedback increment of 2026-12-30, branch `claude/dev-loop-9`, on top of
  `claude/dev-loop-8` (pull request 56). Fixed, each with a test that failed first: the idle lock
  did not count while the app was visible without focus (split screen, open notification shade);
  the lock screen kept a typed passcode, possibly shown in clear, after the app went to the
  background; a TV that refused a cast from the Library gave no message; choosing files after a
  folder import still showed the folder's result and progress.
  Checks: `tool/check.sh` passed with 965 host tests. The lock, privacy, cast, capture, import and
  startup device files passed on the Android emulator and the iOS simulator. The other 23 device
  files were not run on this branch, and no physical phone was used.
- Playback and deletion increment of 2026-12-30, branch `claude/dev-loop-8`, on top of
  `claude/dev-loop-7` (pull request 55). Fixed, each with a test: a finished video started over when
  the app came back; a video resumed from the overlay stayed paused after that; "Delete all now"
  stopped at the first capture it could not delete; a cast error stayed on screen after casting
  ended; the playback server is bound again when iOS took its socket from the suspended app.
  The last one follows Apple's documentation of suspended apps: the loss itself was not reproduced on
  a device, and the test closes the socket by hand. The LAN server of a cast is not covered by it.
  At `42264e7`: `tool/check.sh` passed, and the seven device test files the fixes touch (viewer,
  viewer_interaction, recently_deleted, cast, capture, delete, lock) passed on the Android emulator
  and the iOS simulator. The other 22 files were not run as separate files on this branch.
  A single combined build of all device files was tried and rejected; see `plans/development-process.md`.
- Reliability increment of 2026-12-30, branch `claude/dev-loop-7`: fixed the lens switch (flash
  and zoom), folder import size limit, concurrent deletes, previews of deleted captures, expiry of
  Recently deleted without an app restart, camera files left behind by a killed app (Android
  photos, iOS photos and videos) and leftover `.part` files. Each has a test. `tool/check.sh`
  passed at `ec194aa` (957 host tests). All 29 device test files passed on the Android emulator
  and the iOS simulator: 10 at `84a3cdd`, 19 at `ec194aa`, which differ only in one host test. Not tried on a phone: the flash after a lens switch on
  a real iPhone, and the real folder picker with large videos. The signed `1.0.0+6` bundle does
  not contain these fixes.
- No change, on purpose: the random NAS name of a deleted capture stays in the catalog. Dropping
  it while an upload that timed out still lands would bring the deleted capture back as a new one.
- Version for the rebuild is `1.0.0+6` (2026-12-26). Play Console showed version code 5 already uploaded (2026-11-01, active on internal testing) and code 4 inactive, so the bundle rebuilt from current `main` cannot reuse 5. Where the entries below say "1.0.0+5" for the rebuild, read 6. The app signing page showed an upload key registered and no reset pending. The signed build has not been made: no `android/key.properties` exists in any checkout the agent works in, and the agent does not look for signing files.
- Signed `1.0.0+6` is on the Play internal testing track (2026-12-27). Built from `main` at `abd6a5d`, exported with `git archive` to a folder outside the home folder, with Flutter 3.50.4 and the release command of the checklist; the owner's `key.properties` was copied in unread and removed after the build. `tool/check_bundle.py` passed without `--expect-unsigned`. The bundle's signer (`CN=Quietake upload`, SHA-256 `EB:77:D1:29…71:41:B1`) equals the upload key fingerprint shown on the Play app signing page, so the upload key made on 2026-12-23 is the registered one. Bundle SHA-256 `cd2402ef…2e488ba4`; the bundle and `private-symbols` are kept privately by the owner. The owner dropped the file into Play Console; the release is named "1.0.0 (6) — Reliability fixes", shows "Available to internal testers", and replaces code 5 on that track. The commit is tagged `v1.0.0+6`. Not done: the upgrade from the Play-delivered +5 to +6 on a phone that holds a vault, and any promotion beyond internal testing.
- Open, intermittent, seen 2026-12-26: the Android emulator stopped answering once during a local run of all files and did not exit on `adb emu kill`, as in CI run 51872050314. Not explained; details in `plans/review-fixes.md` under the evidence for P3 to P6. The `viewer_interaction_test` failure of CI run 51976877060 (position 46 ms after "skip back") was a race between the test's pause and the viewer's own start of playback and is fixed in the test.
- Pull requests merged and toolchain moved, 2026-12-24. Merged into `main`: 28 (`archive` 4.7.1, with the fix that accepts the modification time field it writes), 31 (Android Gradle plugin 9.5.3 with Gradle 9.6.0), 38 (key lifecycle fixes K1 to K13) and 39, which carries 27 (`sodium` 4.1.5+1). `main` is on Flutter 3.50.4 / Dart 3.14.4 (revision `fd84ba6`); the CI pin, its revision check, the README and the pubspec constraint (`^3.14.0`) match. Material is imported from `material_ui` 1.14.0, because Flutter 3.50 deprecates `package:flutter/material.dart`. Two test faults showed under 3.50.4 and are fixed without changing an assertion: `idle_lock_test` disposed a key the lock had already freed, and four device test files called `expect` inside a mock channel handler, which 3.50.4 rejects during `pump` (now `expectSync`). Evidence and the limits are in `plans/review-fixes.md` under "Merge of the open pull requests". Pull request 41 then fixed two timing faults in device tests (`capture_test`, `privacy_test`); the full local pass and CI are green on `main` at `19c4485`. The signed 1.0.0 bundle must be rebuilt from this `main` with Flutter 3.50.4. Local SDK: 3.50.4 is a second copy at `~/development/flutter-3.50.4`; the Homebrew `flutter` on the path is still 3.47.7 and no longer resolves this project.
- Pre-rebuild review and test hardening, 2026-12-24 and 2026-12-25, merged as pull requests 43 to 48; `main` is green at `8b2d8be`. Review of `lib/backup`, `lib/crypto` and the native bridges: findings P1 to P7 in `plans/review-fixes.md` (P1 and P2 fixed: the Android background uploader now accepts what the app can write, decision 048; P3 to P6 were deferred then and fixed on 2026-12-26, decision 050; P7 no change), notes per file in `plans/review-log.md`. Test hardening T1 to T6 in the same file: device tests wait for the screen turn around a cast and after an unlock; the `viewer_interaction_test` double tap is timed by a timer (cause of CI run 51525300621 measured); a 30-run loop of the host suite found and fixed a port clash in `media_server_test`, and `settings_access_test` "rename NAS files" did not fail again; the code is reformatted with the Dart 3.14 formatter and CI checks it; the iOS job keeps its limit (decision 049); `crypto` 3.0.8 is on `main` and no pull request is open. Still open from the review: P3 to P6. The signed 1.0.0 bundle must be rebuilt from this `main` with Flutter 3.50.4.
- `plans/review-fixes.md` (whole-project review of 2026-11-17): no item is `planned` any more (2026-11-18). What is left is blocked on the owner or deferred, each with its reason there: R59b (bind the keystore copy to biometrics; needs a real phone), R33 (viewer paging), R81 (screenshots), R13, R28, R36, R37, R40, R58. The owner's open decisions are in `plans/open-questions.md`. Decisions 041 to 047 record what the loop built on 2026-11-18.
- Complete protected source acceptance for 1.0.0+5. The Android Back correction
  keeps native Back routed to the restored content navigator after lock/unlock.
  Source regression, focused Android/iOS lock/privacy checks and native Android
  Back verification passed before this version reservation. Preserve those scopes;
  the signed successor and its Play-delivered upgrade still need separate proof.
- Keep brief capture-confirmation timing in controlled-clock widget coverage.
  Device capture checks verify encrypted media, playback and catalog persistence;
  a loaded device can miss the 180 ms flash between test frames. `capture_flash_motion_test.dart` now covers both the fade and its removal.
- Finish internal Play validation, report coverage and data-preserving upgrades.
  Preserve original vaults and encrypted backups; restore old backups only into
  separate empty targets. Source CI is not signed-artifact or store evidence.
- Play listing and Data safety: `plans/store-listing.md` holds a draft (2026-12-14) of the English listing text, app content declarations and Data safety answers with their reasons. It awaits the owner; three owner decisions are listed there (Cast stream, device IDs, re-reading Google's disclosure on SDK updates). Store icon, feature graphic and eight emulator screenshots were made on 2026-12-14 into the ignored `build/store-artwork/` for the owner to approve; how, and what was seen on the way, is in that file. Draft es, fr and de listing text was added on 2026-12-14 with the app's own terms; it needs native review. Nothing was entered in Play Console. On 2026-12-23 the owner approved the English text and the Data safety answers (device IDs not selected) and chose English only for the listing, and approved the store icon, feature graphic and eight screenshots.
- Unsigned bundle rehearsal repeated on `main` on 2026-12-23 at commit `7523859`: the `git archive` export built a 64.9 MB release bundle and `tool/check_bundle.py` with `--expect-unsigned` passed. In CI for that commit, "Source and unsigned bundle" and "Android integration" passed; "iOS unsigned build" was cancelled because GitHub had no macOS runner, and passed when re-run, so the run for that commit is green. `tool/e2e.sh ios` passed 29 of 29 files locally on the same source before the merge.
- Unsigned bundle rehearsal on `main` (2026-12-15, commit `04663fd`): the committed source, exported with `git archive` and with no `android/key.properties`, built a release bundle with the CI command (`flutter build appbundle --release --obfuscate`), and `tool/check_bundle.py --application-id cam.quietake.app --expect-unsigned --forbid-text /Users/` passed with bundletool 1.18.3. The merged manifest shows version 1.0.0 (5), minimum SDK 24, target SDK 36 and no `AD_ID` permission. The bundle is 64.9 MB. This is not an upload candidate: it is unsigned, and the analyzer, host tests and Gradle unit tests were not rerun in this rehearsal (CI ran them on this commit).
- Release order of work: `plans/release-checklist.md` (draft, 2026-12-17) lists the steps to Android 1.0.0 on Play and who does each.
- Dependency updates (2026-12-17). Merged: `golang.org/x/term` 0.49.0 and `golang.org/x/crypto` 0.61.0. Dependabot resolves `pubspec.lock` with a newer Flutter than the pinned 3.47.7, so its pub updates fail `flutter pub get --enforce-lockfile` (`test_api` 0.7.14 and the `listen` package are not accepted); the lockfile has to be regenerated with Flutter 3.47.7 on the update's branch. `camera` 0.12.2 (pull request 21) was repaired that way, with one test changed for two new required fields of `VideoRecordEventFinalize`; analyzer clean and 921 host tests passed. Held: `archive` 4.7.1 (pull request 28) breaks encrypted ZIP backups even with a good lockfile: four host tests fail with "Encrypted backup failed at entry authentication" (`archive_worker_test`, `identity_migration_test`, two in `portable_backup_test`); the cause inside the package is not found, and 4.5.2 stays. Held: `sodium` 4.1.5+1 needs Dart 3.14, and Android Gradle plugin 9.5.3 needs Gradle 9.6.0. All three held updates merged on 2026-12-24 (first item of this queue). Guava 33.8.0 (pull request 32) failed once in `capture_test` waiting 20 s for the cast of a new photo; the cast backend in that test is a Dart fake that Guava cannot reach, so a timing failure is more likely than the update; the job was re-run. Cause found 2026-12-24: starting a cast turns the screen to landscape, and the test tapped the shutter while it turned; `capture_test` now waits for landscape first (see `plans/review-fixes.md`). Several runs failed on Maven Central answering 429 and were re-run.
- Status bar icons on the lock screen: fixed 2026-12-17. The lock screen set no icon style, so the locked camera's white icons stayed on its light background after the camera closed. `locked_camera_test` covers it (red, then green); host suite 922 passed. Not checked on a device or emulator.
- R90, lock as a key boundary: built 2026-12-23 as "drop key, keep screens", the owner's choice that day over closing the whole session (which would have changed about twenty device test files and the 1.0.0+5 Android Back item). After a lock the vault frees its master key once nothing is saving, importing, exporting or syncing, and takes it back at unlock; a key of another vault is refused. The vault counts work in progress because the crypto library does not guard a freed key. Imports hold the key from the moment the system picker opens, since the picker itself locks the app. Limits: the decrypted library index stays in memory behind the lock; a running sync keeps the key until it ends (the owner confirmed this on 2026-12-23). Tests: `vault_key_drop_test`, `lock_key_drop_test`.
- Review of the key lifecycle before the 1.0.0 rebuild (2026-12-23): nine findings, all fixed on branch `claude/dev-loop-6`, listed as K1 to K9 in `plans/review-fixes.md`. The branch reached `main` on 2026-12-24 (pull request 38). The signed bundle built from `068209d` does not contain them and must be rebuilt after this branch reaches `main`. Still to review before that rebuild: `lib/backup`, `lib/crypto`, the native bridges.
- Keep both protected checks and the existing scoped validation/deadline rules.
  Do not bypass failures or repeat full suites without a concrete reason. `sync_controller_test` "saving settings stores them and then starts a sync" failed now and then with fake WebDAV "Connection closed", last on CI run 49393641951. Cause found 2026-12-14: the test ended while the catalog upload was still running, closing the controller cancelled that upload, and the fake server reported the dropped connection as an uncaught error. The fake server now ignores a client that disconnects mid-request (`test/fake_webdav_server_test.dart`, red then green) and the test waits for the capture's final name instead of any file. Host suite 921 passed; device tests that share the fake server were not rerun. `camera_recovery_status_test` was fixed on 2026-12-06 (it now waits for the status message); on 2026-12-17 it passed 12 times in a row with ten busy processes running (load average about 15), and no full run since the fix has failed on it.
- Coverage: last measured 80.0% of all lines on 2026-11-17 (859 host tests passing; an earlier 92.6% used a narrower file set); the per-file notes and the lowest files are in `plans/review-log.md`. Take the lowest files next.
- Open: a host test that drives real first-run Setup through the recovery screen while
  `Session.start` fails (documents path is a file) segfaults flutter_tester. Calling
  `SetupScreen.onUnlocked` directly after writing the keyfile does not. Cause unfound; the
  crash may be a test-process artifact, but a native key-use-after-dispose is unproven either way.
- Code review sweep: the notes for every file read so far, and what is still unread, are in `plans/review-log.md`. Add a failing test per bug found.
- NAS and simulator checks are authorized for the dev loop. The home NAS needs
  WebDAV credentials that live in HubnerDocs `.secrets`, which this loop must
  not read. A real-NAS run needs a test credential and an empty test folder
  handed over by the owner; until then loopback WebDAV tests stand in.

## Feature ideas (owner answers 2026-11-16, build one small item per iteration, in this order)

Each idea keeps the privacy boundaries in AGENTS.md and needs a decision record first.

1. Slideshow keep-awake: DONE (decision 017). Own `quietake/screen` channel; host test with mocked channel; iOS and Android emulator viewer tests pass; the actual dimming is not observable in them.
2. Albums (tags) cover choice: DONE (decision 018): optional `covers` field plus Tags screen thumbnail, Set cover and Clear cover. Viewer shortcut not built. Host test covers the empty picker only; pick and clear run in `library_test.dart` on devices.
3. Share EXIF strip: DONE (decision 019): JPEG share copies keep only orientation; XMP, IPTC, comments and MPF go too; policy and website wording updated and awaits owner review. Video metadata removal is a later item (meaning unconfirmed).
4. Folder import (decision 020): DONE. `FolderImport` pipeline with encrypted resume ledger, native pickers (`quietake/folder`, Android SAF tree, iOS folder picker), and the Choose folder button with progress and resume. Subfolders not walked. Policy and website sentence added, awaits owner review. Device tests mock the picker channel over real files; the real system folder picker was never driven on a device.
5. Localization (decision 021): DONE for every app screen in es/fr/de (slices 1-5, incl. Settings, portable backup, NAS recovery, tag cover, restore startup). Stays English by decision: vault, sync, import, share and restore layer messages, policy, website, privacy policy screen title/error, `main.dart` startup text. The import and share explanations describe privacy behavior; owner should review their translations. All translations need native review. Owner answered decisions 025-029 on 2026-11-16: 025 B later, 026 A plus rename, 027 rejected, 028 both platforms, 029 yes with generated art. Build order below.
6. Storage view: owner said "whatever is best": drop cache prune (previews are memory only) and pending-upload count; no work planned.
7. NAS restore dry run: owner says the test credentials are in bw-cli. Needs the vault unlocked by the owner (a master password is never typed by the agent); see Queue note.
8. Recently deleted is finished (decision 015, policy wording approved and applied).

Ideas from related privacy camera and vault projects (added 2026-11-16, none started; checked against `lib/`, none exists yet):

- Lock now: DONE (decision 023): the Gallery button existed; Android Quick Settings tile added (`LockTileService`, bridge to the `quietake/privacy` channel, `ScreenPrivacy.onLockNow`, es/fr/de labels). Host test covers the Dart handler; Android build, install, service registration and `privacy_test.dart` pass. Not verified: an actual tile tap locking an unlocked app (`cmd statusbar click-tile` ran without error but no unlocked vault was driven); iOS has no equivalent.
- Recovery key drill: first step DONE (decision 022): Settings "Check my recovery key" compares a typed key with the vault key, es/fr/de, host tests; Android and iOS privacy and portable device tests still pass (no device test drives the dialog). Fixed after review: the dialog now clears a typed key when the app pauses (content stays alive behind the lock); `lock_test.dart` (7 cases) passes on Android and iOS and `privacy_test.dart` (8) on both after the pause-clearing changes. A saved last-matched date and a 90-day reminder line now show in Settings (wording is a draft for owner approval; no notification).
- Redacted share copies: DONE for one photo (decision 024): `redactToPng`, `RedactScreen` (drag, undo, Done) and a share dialog button; copy shares as a metadata-free PNG, es/fr/de text, host tests; `sharing_test.dart` passes on both devices. `redact_screen.dart` and `share_media.dart` redaction path reviewed, no further defect (photos over 40 megapixels are scaled down while decoding; a real huge photo was not tried). Bug fixed: a hidden area or image under 16 px made `redactToPng` throw (`clamp` with min above max); now one flat block, tests added. Section chips (3x3 thirds) give keyboard and screen-reader use; a device test now drives the editor through a section chip on Android and iOS (shared copy is a PNG, vault original unchanged; the drag gesture itself is still host-test only); finer placement and face detection are not built; several photos work (below) and `sharing_test.dart` covers two photos on both devices.
- Encrypted share: decision 025 option B, layout approved. Slices 1-5 done: format doc, Dart writer/reader, frozen vectors, Go `-share` reader, share dialog checkbox with one-time passphrase, Import screen "Open encrypted share" (host suite 839 passed; Android and iOS `import_test.dart` pass; wording is a draft for owner approval). Slice 5 reviewed, no defect (a bundle over 20 entries reports per-item errors; the app writes at most 10). Readers (Dart and Go) reject more than 100 entries; a wrong passphrase gets three tries. Not verified: native `pickShare` picker on a device, a real two-phone share.
- Capture while locked: decision 028 accepted for both platforms; slices 1-3 done (`pending_crypto.dart`, `pending_key_store.dart`, `locked_capture_store.dart` published at unlock; host suite 802 passed, iOS `startup_test.dart` passes; next slice 4a built: in-app lock screen Camera button and photo-only `LockedCameraScreen` (host suite 804 passed; `locked_camera_test.dart` passes on the Android emulator with the real camera and on iOS without one; no physical phone); pending files stay out of library, sync and portable listings (tested) and the format is in `docs/container-format.md`; Android Quick Settings tile done (host suite 834 passed, emulator test passes; real lock screen unverified); next: iOS Lock Screen control; policy wording for the locked camera, plain icon, hidden areas, encrypted share and random NAS names was approved and published 2026-11-17 (decision 030); tile labels now follow the plain icon (`TileLabel`, es/fr/de strings; Kotlin compiles and JVM tests pass; not seen on a device, and the tile picker still shows the manifest name Quietake); iOS Lock Screen control slice 1 built (decision 028, extension target `QuietakeControl`; simulator build, install, `startup_test` and `locked_camera_test` pass; gallery, tap and signing unverified; the phone must be unlocked, so a camera over a locked phone needs a larger LockedCameraCapture slice, owner call); the rest is in the decision (v1 unchanged). Original idea: open the camera from the lock screen and seal each capture to a vault public key...
- Provenance proof: decision 027 rejected by owner. Original idea: at capture, record a SHA-256 hash and time in the private catalog and sign it wi...
- NAS metadata hardening: decision 026 accepted with a five-slice plan; slices 1-3 done behind `SyncService(useRandomNames)`, off in the app (host suite 770 passed); slice 4 done (Go `names.go` restores capture names from the catalog; `check_interop.dart` covers it); lost-mapping rebuild by ciphertext match done (host suite 773 passed); `SyncController(useRandomNames)` exists, off in the app; in-app NAS restore maps names; catalog limit now 2 MiB; next: owner review of wording and device tests before enabling; slice 5 service `SyncService.renameRemote` done; Settings action done (dry run, confirm, older-version warning, en/es/fr/de; host suite 829 passed); enabled in the app for new uploads (`Session.randomRemoteNames`; device tests opt out); Android background uploader now takes the mapping (it never uploads an unmapped capture, so with random names it only removes files and uploads the catalog; owner call whether to let it choose names and report pairs); next: device-run the random path, release note about older versions. Original idea: pad uploads to size buckets and use random remote names, so the server learns le...
- Neutral app icon: decision 029 accepted; slices 1-3 done (alias, channel, Settings row with warning; host suite 782 passed; Android `privacy_test.dart` passes); Settings switch device-tested on the Android emulator; slice 4 iOS alternate icon done (icon only, system alert, device test reads state only); iOS row wording variant added (`settingsPlainIconBodyIos`, name stays Quietake; host suite 782 passed, not driven on iOS); owner to review wording (drafts in decision 030) and look at the icon; next: 028 iOS control. Original idea: an optional plain icon and name (Tella camouflage) through an Android activity a...

Build-on ideas (added 2026-11-17, none started; each extends a finished decision and needs its own decision record or a slice in the existing one). Not re-proposed: size padding (026 option B, out) and provenance proof (027, rejected).

- Open a share from other apps (decision 031): DONE on Android and iOS (VIEW filters / document type, bounded private copy, opened after unlock through the Import dialog; host suite 847 passed; emulator filters and iOS simulator `openurl` copy verified; no real Open with and no iOS dialog check). Policy sentence F awaits the owner.
- Passphrase handoff in person (extends 025): offer to show the one-time share passphrase as an on-screen QR code, so it travels by a different path than the bundle. Shown once, never saved; no camera scanning needed on the sender.
- Videos in the locked camera (extends 028): the lock screen camera is photo-only. Recording while locked needs a sealed streaming path, a size cap and a stop on screen-off; decide whether it is worth the larger plaintext window first.
- Waiting-photo count after unlock (extends 028): DONE (decision 028 note): one snackbar after unlock with the published count, en/es/fr/de; host suite 848 passed; translations need native review.
- Several photos at once in redaction (extends 024): DONE (decision 024 note): one editor page per selected photo, areas kept per photo; host suite 851 passed; face-box suggestions not built (needs a dependency decision).
- Subfolders in folder import (extends 020): DONE except folder-name tags (decision 032): Include subfolders switch, off by default, Android and iOS walk up to 6 levels; host suite 850 passed; real tree walk unverified; policy sentence G awaits the owner before release.
- Tag from the viewer (extends 018): DONE (decision 018 slice 3): Details dialog button per tag sets the capture as that tag's cover; host suite 849 passed; translations need native review.

## Done

- Feature from the ideas list: backup check reminder (decision `005-backup-check-reminder.md`). The last full check date is saved per share and Check backup shows a reminder after 30 days or when never checked. Tests in `sync_settings_test.dart`, `backup_verification_test.dart` and `backup_screen_test.dart`. Reminder shows only after the first sync of a launch; no notification. Host suite 627 passed, analyzer clean, iOS `backup_test.dart` passed (4 cases, 56.3 s). Android not run.
- Feature from the ideas list: "Check backup only" on the ZIP restore screen (decision `014-restore-dry-run.md`), staging and authenticating without committing. Device test in `integration_test/portable_test.dart` (iOS, 6 cases, 82.8 s); host test for the missing-input message. Host suite 643 passed, analyzer clean. Android not run.
- Feature from the ideas list: Moments (decision `013-moments.md`): month list from file names on the Tags screen, opening the Library filtered by month (`LibraryQuery.month`, removable chip). Tests: `library_query_test.dart`, `moments_screen_test.dart`, `gallery_selection_test.dart`. Host suite 642 passed, analyzer clean, iOS `library_layout_test.dart` passed (1 case, 66.7 s). Android not run; extra Tags app bar icon fit on narrow screens is only checked by that iOS run.
- Feature from the ideas list: burst of five photos on shutter long press (decision `012-burst-capture.md`), sequential through the normal private save path; test `capture_burst_test.dart`. Found: the shutter's default tooltip claims the long press (manual trigger via `TooltipTheme`); the gesture and custom action sit in `MergeSemantics` so the shutter keeps one labeled node. Host suite 638 passed, analyzer clean, iOS `capture_test.dart` passed (1 case, 2 skipped, 49.3 s). Android and a real device burst not run.
- Features from the ideas list, details in their decision records `006` to `011`: capture grid overlay, Tags sort by count, viewer slideshow, tap to focus and meter, capture self timer, focus and exposure lock. Each has host tests and passed iOS e2e; Android emulator later passed the capture, library and viewer tests.
- Sanity run (iterations 150 and again after Recently deleted): Go recovery checks and `dart run tool/check_interop.dart` pass (nothing under `recover/` or crypto changed since). `docs/portable-backup.md` now describes Check backup only; no other doc drift found for the new camera, viewer, Moments or Tags features (README and website do not list them).
- Bug fixed: a failed camera lens switch left a dead controller (`CameraController.setDescription` closes the old camera before opening the new one), so the preview and shutter stopped working. `_flipCamera` now reopens the camera on the same lens and still shows "Could not switch camera. Try again." (red/green in `camera_recording_start_test.dart` with a fake that rejects a closed camera). Host suite 594 passed, analyzer clean, iOS `camera_lifecycle_test.dart` passed (2 cases, 35.1 s). Android not rerun; a real failing switch was not tried on a device. Same file also covers a denied microphone and a camera that cannot open with audio ("Could not start video", photo preview returns). `camera_cast_orientation_test.dart` covers landscape while casting; `camera_album_test.dart` covers the unreadable tag list message. Remaining `capture_screen.dart` gaps: recording paths and some controls.
- Host test (`camera_cast_orientation_test.dart`): landscape follows a cast session, a refused lock shows "Could not update camera orientation.", a photo while casting loads on the TV (skipped without a LAN address). Remaining `capture_screen.dart` gaps: recording paths and some controls.
- Host tests, iterations 55-87, all passing and no defect: gallery Reset view, Set up backup, vault Retry, viewer return and catalog Retry (`gallery_selection_test.dart`); viewer swipe, zoom, oversize photo and video pause/resume (`viewer_actions_test.dart`, `viewer_test.dart`, `viewer_video_test.dart`); cast picker connect, Settings subscreens, share retry, Setup restore entries; catalog size limits (`private_catalog_test.dart`); idle lock (`idle_lock_test.dart`); post-restore lock screen (`app_start_failure_test.dart`). Lessons: tap handlers whose continuation does file IO must run inside `tester.runAsync`, and pushed screens that start file IO need pumping inside `runAsync`.
- Bug fixed: cancelling the Settings "Show recovery key" passcode prompt disposed its text controller while the dialog was still animating out (debug assertion "TextEditingController was used after being disposed"). The prompt is now a small widget that owns its controller (red/green `settings_access_test.dart`, which also covers empty-save and unreadable-keyfile messages). Host suite 578 passed, analyzer clean, iOS `lock_test.dart` passed (7 cases, 74.4 s). Android not rerun. Sweep of every `TextEditingController` in `lib/`: all others are `State` fields disposed in `dispose`; no other dispose-after-pop case.
- Bug fixed: typing in the NAS recovery and portable backup fields (soft keyboard sends no pointer or hardware key events) did not reset the idle-lock timer, so a 1-minute timeout could lock mid-entry and clear the NAS draft. Their fields now call `PrivacyScope.activity()` like Settings and Change passcode (red/green `typing_activity_test.dart`). Host suite 560 passed, analyzer clean, iOS `portable_test.dart` (5 cases, 73.8 s) and `nas_recovery_test.dart` (6 cases, 146.5 s) passed. Android not rerun. Other fields not changed: name/tag/search entries are short; Setup has no session timer.
- Bugs fixed earlier: Gallery Settings with unreadable saved NAS details now shows "Could not read saved NAS details. Try again."; after a failed session open Setup no longer reappears and the lock screen shows "Could not open the vault" (`gallery_selection_test.dart`, `app_start_failure_test.dart`).
- A widget test that ran the full export (isolate worker plus file IO) under
  `testWidgets` hung with no output after 3 minutes even with `runAsync` polling.
  Not diagnosed further; export success/save paths stay covered by
  `portable_backup_test.dart` and `integration_test/portable_test.dart`.
- Widget tests that delete the last capture, delete a tag or merge tags pass their body, then
  `session.close()` hangs because `catalog.load()` never completes in the widget zone. A plain
  `test()` running create, merge, delete, load and close on `PrivateCatalog` finishes at once,
  so the catalog is not stuck; this is a widget-test zone artifact. Success paths stay covered by
  `private_catalog_test.dart` and device e2e; widget success tests are omitted until the zone
  cause is found.
- `testWidgets` swaps in a mock HTTP client answering 400; loopback `FakeWebDavServer` tests set `HttpOverrides.global = null` first.
- Widget tests that touch real files must start that IO inside `tester.runAsync` (also a tap whose handler writes); bare file IO in `testWidgets` never completes.
- The 1.0.0+4 source passed both protected checks and complete hosted Android
  acceptance. Offline policy access, native notices and the published policy match.
- Source uses MPL 2.0 with independent recovery contracts and synthetic tests.
- Root privacy gates, encrypted backup and recovery, explicit sharing and Cast
  retain their established boundaries. The Back correction changes navigation
  ownership without changing encryption or vault identity.
- Release preparation retains immutable artifacts, private symbols and separate
  owner-controlled app/upload signing identities. Public CI has no signing or
  publishing credentials.
