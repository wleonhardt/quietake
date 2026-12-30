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

Seen in Play Console on 2026-12-29: the app is a "Draft app" with the temporary
name "cam.quietake.app (unreviewed)" and production is inactive. All eleven
setup tasks are done: the dashboard no longer shows the setup list and closed
testing is unlocked. The changes wait in Publishing overview; nothing was sent
for review.
The answers come from `plans/store-listing.md`, approved on 2026-12-23.

- Done 2026-12-27: the signed bundle is on the internal testing track.
- Done 2026-12-29: privacy policy, sign in details, ads, target audience, Data
  safety, government apps, financial features, health, app category and contact
  details were entered and saved. The advertising ID declaration ("No") was
  saved too. Nothing was sent for review in Publishing overview.
  - The contact details (email and website) were published at once; that dialog
    only offers "Save and publish".
  - The reviewer note for app access was not entered. The "No, nothing is
    restricted" answer has no notes field.
  - The tags Camera and Photography were not set.
- Done 2026-12-29: content rating. The owner accepted IARC's Terms of Use in
  chat. The category is "All Other App Types", the contact email is
  `hello@quietake.cam` and every question is answered "No". The ratings are
  ESRB Everyone, PEGI 3, USK all ages, ClassInd all ages and IARC generic 3+.
- Done 2026-12-29: store listing. The name `Quietake: Private Camera`, both
  descriptions, the icon, the feature graphic and the eight phone screenshots
  (in the approved order) are saved. In the "AI asset declaration" the icon and
  the feature graphic are labeled as created or edited using AI, because the
  owner said an AI tool drew the icon. The screenshots are real captures and
  are not labeled. Google shows an AI label on labeled assets in the store.
- Done 2026-12-29: the "Closed testing - Alpha" track is set up. The country is
  the United States, the tester list is "Quietake personal internal test"
  (three people), the feedback address is `hello@quietake.cam`, and release
  `6 (1.0.0)` with the approved en-US release notes is saved on the track.
- Done 2026-12-29: the owner approved the submission and all 14 changes were
  sent. Publishing overview shows "Changes in review". The Console runs its
  quick checks once more and sends the changes to Google when they pass; the
  first run passed. Google states that reviews are typically completed within
  7 days. Managed publishing is off, so approved changes go live at once.
  Not verified: that the second quick check passed.
- Seen 2026-12-30: Google approved and published the changes. Publishing
  overview shows "Last published on December 29, 2026" and no changes in
  review. The "Closed testing - Alpha" track is Active with release `6 (1.0.0)`.
- Done 2026-12-30: trader status. The owner declared the developer account a
  non-trader account and consented to the public developer profile. The public
  developer email was changed to `hello@quietake.cam` first; the profile also
  shows the owner's legal name and country. The banner is gone.
- Next: get at least 12 testers opted in to the closed test. The list has three
  people now. Testers join at
  `https://play.google.com/apps/testing/cam.quietake.app`.
- Verified 2026-12-29: this account must run a closed test before it can apply
  for production. The dashboard asks for a published closed testing release, at
  least 12 testers opted in (0 now) and a closed test that runs with at least 12
  testers for at least 14 days. The three internal testers do not count.
- Then "Apply for production" and answer Google's questions about the closed
  test. Not verified: how long Google takes to answer.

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
