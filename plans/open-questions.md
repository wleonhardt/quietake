# Open questions

## Open

- Store release timing remains undecided.
- Translations (de, es, fr) of every in-app wording draft and of the store listing (`plans/store-listing.md`) need native review. The English wording was accepted by the owner on 2026-11-18.
- iOS export compliance: `ITSAppUsesNonExemptEncryption` is not set, so every App Store Connect upload will ask. The app encrypts the user's own files with libsodium; whether that is exempt is a legal statement for the owner to make.
- Lock as a key boundary (review item R90), built 2026-12-23 in the smaller form you chose that day ("drop key, keep screens"). One thing for you to confirm: a backup sync that is running when the app locks keeps the key until that sync ends, like a save or an import, so a long first backup is not interrupted by the lock. The other choice is to stop the sync at lock and resume at unlock. Default: let it finish. Earlier text of the question: you chose to close the session on lock. Three things depend on it staying open: the policy sentence that an import may finish while locked, Lock now saving a running recording, and the 1.0.0+5 check that Android Back returns to the restored screen after unlock. Options: (a) close the session only after running saves and imports finish, drop the restored screen and change the policy sentence and that acceptance item; (b) keep the session but stop sync and clear decoded media on lock, as today plus sync; (c) leave as is. Which?
- Viewer paging (review item R33): the viewer moves to the next capture with a vertical swipe, on purpose and with tests. Other photo apps page sideways and close on swipe down. Keep vertical, or switch?
- Decision 029: look at the generated gray icon on a real launcher.
- NAS restore dry run: the agent shell still sees `bw` locked; unlock it (the agent never types the master password) and hand over an empty test folder.
- Real-device checks nobody has done yet: the saved photo size after decision 034, a tile tap and "Open with" while the plain icon is on, pinch zoom, the flash button, biometric unlock once decision 033's second part is built.
- Biometric binding (decision 043, part 2; review item R59b): not built. It replaces the app's own fingerprint or face prompt with the keystore's, on both platforms, and cannot be checked on an emulator or simulator. Do you want it built now, with you checking unlock, cancel, a newly enrolled finger and "off" on an Android phone and an iPhone before it is merged? Default: wait for that check.

- Play listing draft (`plans/store-listing.md`): approve or edit the English listing text and the Data safety answers. One choice still needs you: whether to select "Device or other IDs" for the Cast SDK (default: no, Google says its logs hold no traceable identifier).

## Resolved

- 2026-12-23 (owner, release decisions):
  - Recovery key words (decision 041): keep the 21 EFF words. No change to the app.
  - Policy draft H (decision 030): approved and published in `assets/privacy-policy.json` and `website/app-privacy.html` (updated date December 23, 2026).
  - Recovery key check wording (decision 042) and Setup welcome and restore wording (decision 046): approved as built.
  - Recovery key screen on a small phone: leave it as it is.
  - Lock as a key boundary (R90): wait for running saves and imports, then drop the key; asked how to build it, the owner chose "drop key, keep screens" over closing the whole session. Built the same day.

- 2026-12-14 (owner): Data safety does not declare the Cast media stream as collected photos and videos (`plans/store-listing.md`, reading A). The listing text and the policy state that the stream is unencrypted on the local network.

- 2026-11-18 (owner, answers to the review questions):
  - Decision 033: bind the keystore key to biometrics and make biometric unlock a Settings switch, off by default. Clear a saved backup server when a brand-new vault is created.
  - Decision 034: video quality becomes a setting (720p, 1080p, 4K), 1080p by default.
  - Decision 024: a hidden area is one flat black block; the app says "covered".
  - Share metadata: PNG copies lose their metadata too; the changed policy, website and dialog sentences are drafted for approval. Video stays unchanged.
  - Restore gate: offer "Discard the unfinished restore" after a failed retry.
  - Sync: skip and report a server file that does not authenticate; cap a download of unknown size at 4 GiB.
  - Camera layout: controls go outside the picture.
  - Decision numbers: public records continue from 041; 027 (old meaning) and 036 to 040 in code comments are private-history records.
  - CI: run the selector from the base commit, add a pinned `govulncheck`, and add an iOS build job (no second Android API level).
  - Recovery tool: add a release workflow that builds binaries with checksums.
  - Share bundle: both readers refuse a colon and Windows device names.
  - Lock: close the session on lock and rebuild it on unlock.
  - Library index: keep the format, raise the size cap.
  - Recovery key: add a 24-word form; base64 stays valid everywhere.
  - Decision 031: the Android "Open with" filter stays narrow. Decision 028: the iOS control stays as it is, no capture extension. Decision 032: folder names do not become tags. Release code shrinking: not now.
  - Policy sentences F and G approved as written. Website wording drafts of review item R80 approved. English in-app wording drafts accepted.

- 2026-11-17 (owner): policy drafts A to E approved and published (decision 030); background job keeps foreground-assigned random names (026); Quick Settings tile label follows the plain icon and the iOS Lock Screen control is approved to build (028).
- 2026-11-16 (owner): decision 025 option B layout approved; decision 026 Settings rename action approved, with random names for new uploads enabled after it; decision 028 OS-level entry approved for both platforms; policy sentences are drafted by the agent for owner approval.
- Original source uses MPL-2.0.
