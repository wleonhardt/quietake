# Release checklist: Android 1.0.0 on Play

Status: draft, 2026-12-17. Written by the agent for the owner; not yet approved.

This is the order of work for the first Play release of `cam.quietake.app`
version 1.0.0 (6). iOS is not part of it. Each step says who can do it. "Owner"
means only the owner: the agent does not read signing files, type passwords, or
use Play Console. Facts that were not checked are marked "not verified".

## 1. Decisions that change the app (owner)

Answered on 2026-12-23 (recorded in `plans/open-questions.md`): keep the 21 EFF
recovery words; policy draft H approved and published; the wording of decisions
042 and 046 approved; the recovery key screen stays as it is.

Lock as a key boundary (R90) was built the same day in the form the owner chose,
"drop key, keep screens". `plans/next-up.md` says what it does and its limits.

## 2. Store listing (owner approves, agent has drafted)

- Done 2026-12-23: the owner approved the English text, declarations and Data
  safety answers in `plans/store-listing.md`, with "Device or other IDs" not
  selected.
- Done 2026-12-23: the owner approved the store icon, the feature graphic and
  the eight screenshots in `build/store-artwork/`. That folder is ignored by
  git and exists only on the owner's computer: copy it somewhere safe before
  cleaning the build folder, or remake it with the steps in
  `plans/store-listing.md`.
- Done 2026-12-23: the listing is published in English only. The Spanish,
  French and German drafts wait for a later release.

## 3. Source ready (agent)

- `main` passes "App checks" in CI.
- Unsigned rehearsal: export `main` with `git archive`, build with
  `flutter build appbundle --release --obfuscate --split-debug-info=build/private-symbols`,
  then `python3 tool/check_bundle.py <bundle> --application-id cam.quietake.app --expect-unsigned --forbid-text /Users/`.
  Last passed on 2026-12-23 at `7523859` (the merge of the key drop behind the
  lock screen and policy draft H). Repeat it if `main` changes before the
  release.
- `pubspec.yaml` holds the version to release. It is `1.0.0+6` now, tagged
  `v1.0.0+6` and on the internal testing track since 2026-12-27; the tag
  before it is `v1.0.0+4`. Play already holds version code 5 (a bundle uploaded on
  2026-11-01, active on the internal testing track, seen in Play Console on
  2026-12-26), and Play accepts a version code only once, so the rebuild
  takes 6.

## 4. Signed bundle (owner)

- Keep the upload keystore and `android/key.properties` outside git, with a
  private backup. `android/app/build.gradle.kts` reads `key.properties` when it
  exists.
- Build from a clean checkout of the release commit with the same command as
  the rehearsal.
- Run `python3 tool/check_bundle.py <bundle> --application-id cam.quietake.app --forbid-text /Users/`
  without `--expect-unsigned`. It rejects an unsigned bundle and a debug
  certificate.
- Keep `build/private-symbols` privately; it is needed to read crash traces.
- Tag the release commit (`v1.0.0+6`) after the bundle is accepted by Play.

## 5. Play Console (owner)

- Enter the listing, artwork, content rating, app access note, Data safety
  answers and the privacy policy URL from `plans/store-listing.md`.
- Upload the signed bundle to the internal testing track first.
- Not verified: whether this developer account must run a closed test with 12
  testers for 14 days before production. Play Console shows the requirement on
  the production track page.

## 6. Checks on a real phone, from Play (owner, agent can assist if authorized)

- Upgrade from the Play-delivered +5 to +6 on a phone that holds a vault. The
  vault opens, captures play, and backup still verifies. Keep a copy of the
  original vault and backup; restore old backups only into a separate empty
  target.
- The checks nobody has done on a device yet, listed in
  `plans/open-questions.md`: saved photo size, tile tap, "Open with" while the
  plain icon is on, pinch zoom, the flash button, the gray icon on a launcher.

## 7. Production (owner)

- Promote the tested bundle; do not rebuild.
- After release: watch Play pre-launch report and Android vitals.

## Not blocking 1.0.0

Biometric keystore binding (R59b), viewer paging (R33), the NAS restore dry
run, and the dependency updates that are held (see `plans/next-up.md`).
