# Open questions

## Open

- Store release timing remains undecided.
- Translations (de, es, fr) of every in-app wording draft and of the store listing (`plans/store-listing.md`) need native review. The English wording was accepted by the owner on 2026-11-18.
- Policy draft H in decision 030 (PNG share copies now lose their metadata; two policy sentences and the website page still say they do not): approve, edit or reject.
- iOS export compliance: `ITSAppUsesNonExemptEncryption` is not set, so every App Store Connect upload will ask. The app encrypts the user's own files with libsodium; whether that is exempt is a legal statement for the owner to make.
- Lock as a key boundary (review item R90): you chose to close the session on lock. Three things depend on it staying open: the policy sentence that an import may finish while locked, Lock now saving a running recording, and the 1.0.0+5 check that Android Back returns to the restored screen after unlock. Options: (a) close the session only after running saves and imports finish, drop the restored screen and change the policy sentence and that acceptance item; (b) keep the session but stop sync and clear decoded media on lock, as today plus sync; (c) leave as is. Which?
- Viewer paging (review item R33): the viewer moves to the next capture with a vertical swipe, on purpose and with tests. Other photo apps page sideways and close on swipe down. Keep vertical, or switch?
- Decision 029: look at the generated gray icon on a real launcher.
- NAS restore dry run: the agent shell still sees `bw` locked; unlock it (the agent never types the master password) and hand over an empty test folder.
- Real-device checks nobody has done yet: the saved photo size after decision 034, a tile tap and "Open with" while the plain icon is on, pinch zoom, the flash button, biometric unlock once decision 033's second part is built.
- Recovery key words (decision 041): the app shows 21 words from the EFF list it already ships, not the 24 BIP39 words named in the option you chose. Fewer words, no second word list, but no wallet tool reads them. Keep 21 EFF words, or switch to 24 BIP39 words before release? Default: keep 21.

- Recovery key confirm step (decision 042): Setup now asks "Type word N, or paste the whole key" after "I saved it". Wording to approve: title "Check your saved copy"; body "Look at the copy you saved, not at this phone. Type word {N}, or paste the whole key."; error "That is not word {N}. Check your saved copy."; buttons "Confirm" and "Show the key again". Also: one word, or more? Default: one.

- Setup welcome and restore wording (decision 046), to approve: title "Welcome"; body "Quietake keeps your photos and videos encrypted on this phone. You choose a passcode to open them. Nobody can reset it for you, so you also get a recovery key to keep."; buttons "Create a new vault" and "Restore a vault I already have"; restore page "Choose what you have." with "I have a recovery key" ("For the encrypted files on this phone, or to start again with the same key. You choose a new passcode."), "Restore an encrypted ZIP" ("A backup file saved from Quietake. You need its recovery key.") and "Restore from NAS with backup passphrase" ("Downloads your captures from your backup server. You need the server address and the backup passphrase.").

- Biometric binding (decision 043, part 2; review item R59b): not built. It replaces the app's own fingerprint or face prompt with the keystore's, on both platforms, and cannot be checked on an emulator or simulator. Do you want it built now, with you checking unlock, cancel, a newly enrolled finger and "off" on an Android phone and an iPhone before it is merged? Default: wait for that check.

- Recovery key screen on a small phone (seen at 1080 by 1920 pixels): the "I saved it" button is below the fold, and the 21 words wrap two or three to a line. Both follow from earlier decisions: the words are one line of selectable text so that a paste keeps them whole (decision 041), and Done is the only way out (decision 038). Options: (a) leave it; (b) keep the button pinned at the bottom of the screen while the page scrolls; (c) show the words in a fixed grid of three columns, which needs a different answer for copying. Default: (a).

- Play listing draft (`plans/store-listing.md`): approve or edit the English listing text and the Data safety answers. One choice still needs you: whether to select "Device or other IDs" for the Cast SDK (default: no, Google says its logs hold no traceable identifier).

## Resolved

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
