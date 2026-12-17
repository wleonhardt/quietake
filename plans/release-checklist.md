# Release checklist: Android 1.0.0 on Play

Status: draft, 2026-12-17. Written by the agent for the owner; not yet approved.

This is the order of work for the first Play release of `cam.quietake.app`
version 1.0.0 (5). iOS is not part of it. Each step says who can do it. "Owner"
means only the owner: the agent does not read signing files, type passwords, or
use Play Console. Facts that were not checked are marked "not verified".

## 1. Decisions that change the app (owner)

Settle these first, because each can change code or policy text and a later
change means a new build. They are described in `plans/open-questions.md`.

- Recovery key words: keep 21 EFF words or switch to 24 BIP39 words. This is the
  key people write down, so it cannot change after release without care.
- Lock as a key boundary (R90): choose an option.
- Policy draft H (decision 030): the policy and the website still say PNG share
  copies keep their metadata, which is no longer true.
- Wording for the recovery key check (decision 042) and Setup welcome
  (decision 046).
- Recovery key screen on a small phone: "I saved it" is below the fold and the
  words wrap unevenly. Both follow from decisions 038 and 041; see the open
  question.

After the answers, the agent implements them, runs the checks in
`plans/development-process.md` and merges to `main`.

## 2. Store listing (owner approves, agent has drafted)

- Approve or edit the English text, declarations and Data safety answers in
  `plans/store-listing.md`. One choice is open: "Device or other IDs".
- Approve the artwork in `build/store-artwork/` (ignored by git; remake it with
  the steps in `plans/store-listing.md` if the folder is gone).
- Spanish, French and German listing text is a draft. Either have a native
  speaker read it or publish English only.

## 3. Source ready (agent)

- `main` passes "App checks" in CI.
- Unsigned rehearsal: export `main` with `git archive`, build with
  `flutter build appbundle --release --obfuscate --split-debug-info=build/private-symbols`,
  then `python3 tool/check_bundle.py <bundle> --application-id cam.quietake.app --expect-unsigned --forbid-text /Users/`.
  Last passed on 2026-12-15 at `04663fd`. Repeat it on the commit that will be
  released.
- `pubspec.yaml` holds the version to release. It is `1.0.0+5` now; the last
  tag is `v1.0.0+4`.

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
- Tag the release commit (`v1.0.0+5`) after the bundle is accepted by Play.

## 5. Play Console (owner)

- Enter the listing, artwork, content rating, app access note, Data safety
  answers and the privacy policy URL from `plans/store-listing.md`.
- Upload the signed bundle to the internal testing track first.
- Not verified: whether this developer account must run a closed test with 12
  testers for 14 days before production. Play Console shows the requirement on
  the production track page.

## 6. Checks on a real phone, from Play (owner, agent can assist if authorized)

- Upgrade from the Play-delivered +4 to +5 on a phone that holds a vault. The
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
