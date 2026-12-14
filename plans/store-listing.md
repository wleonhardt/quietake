# Play store listing and Data safety draft

Status: planned. Drafted 2026-12-14 for the owner to approve, edit or reject. Nothing here has
been entered in Play Console. The agent has not seen the Console, so field names and limits
follow Google's public help pages as read on 2026-12-14.

Sources: the published policy (`website/app-privacy.html`, updated 2026-11-18), `README.md`,
`android/app/src/main/AndroidManifest.xml`, Google's
[Cast SDK data disclosure](https://developers.google.com/cast/docs/android_sender/data_disclosure)
and Google's
[Data safety help page](https://support.google.com/googleplay/android-developer/answer/10787469).

Google's review does not check Data safety answers for accuracy. The developer is responsible
for them, so each answer below gives its reason.

## Store listing (en-US)

Translations into es, fr and de follow once the English text is approved, so that edits are not
translated twice. They will need native review like the in-app text.

### App name (limit 30)

```
Quietake: Private Camera
```

### Short description (limit 80)

```
A camera with an encrypted vault. Your photos and videos stay on your phone.
```

### Full description (limit 4000)

```
Quietake is a camera that keeps what you capture in an encrypted vault inside the app. Photos and videos do not go to the system gallery, and there is no Quietake account and no Quietake cloud.

CAPTURE
• Photos and videos are encrypted on the phone and the unencrypted camera file is deleted.
• Grid, self timer, burst, tap to focus, focus and exposure lock, zoom and flash.
• A Camera button on the lock screen and a Quick Settings tile take photos while the vault is locked. You can view them only after you unlock.

KEEP
• A passcode protects the vault. Fingerprint or face unlock is optional and off by default.
• A recovery key of 21 words opens your vault if you forget the passcode. Nobody can reset the passcode for you, so keep the key somewhere other than the phone.
• Favorites, tags, tag covers, search and a month view. Names and tags are encrypted too.
• Recently deleted keeps a deleted capture for 30 days. You can turn this off.
• Screenshots, screen recording and the app-switcher preview are blocked.
• The app locks when you leave it and after an idle time you choose.
• An optional plain gray icon named Tools. It changes the home screen only; the app still appears in the app list and system settings.

BACK UP TO YOUR OWN SERVER
• Optional backup to an HTTPS WebDAV server that you choose, such as a home NAS.
• Only encrypted files are uploaded. The server can see file sizes and connection details, not your pictures.
• Check backup reads the server copies back and verifies them.
• You can also save one encrypted ZIP through the Files picker.
• A free, open-source recovery tool for computers opens your backup with the recovery key, without the app.

SHARE ON YOUR TERMS
• Sharing gives the app you pick an unencrypted copy. JPEG and PNG copies lose their metadata by default. Video copies are not changed.
• Hide parts of a photo with solid blocks before you share it.
• Or share an encrypted bundle with a one-time passphrase.
• Import photos and videos from files or a folder you select. The originals are not changed.

WHAT TO KNOW BEFORE YOU INSTALL
• If you lose both the passcode and the recovery key, your captures cannot be recovered.
• Uninstalling the app deletes the vault on the phone.
• Casting to a TV sends the selected media unencrypted over your local network to the receiver. Locking the app stops casting.
• The app includes the Google Cast SDK, which sends anonymous usage and diagnostic logs to Google. This cannot be turned off. The privacy policy explains it.
• Quietake has not had an independent security audit.

Quietake is open source under MPL-2.0. Source code, the file format and the threat model are public.

For adults aged 18 and older.

Website: https://quietake.cam
Privacy policy: https://quietake.cam/app-privacy.html
Source: https://github.com/wleonhardt/quietake
```

Notes on this text:

- "JPEG and PNG copies lose their metadata by default" matches the app and the README, but the
  published policy still says PNG copies are unchanged. Policy draft H (decision 030) must be
  approved and published before this sentence goes live.
- "21 words" depends on the open question about 21 EFF words or 24 BIP39 words.
- "off by default" for biometrics matches decision 043 part 1.
- The JPEG copy keeps its orientation field. "Lose their metadata" leaves that out for brevity;
  the policy states it exactly.

### Release notes for 1.0.0 (limit 500)

```
First public release.

If you used an earlier test build: after updating, Settings offers "Give NAS files random names". Older versions of Quietake cannot open a backup whose files have random names, so update Quietake on every phone before you use it.
```

### Other listing fields

| Field | Draft |
| --- | --- |
| App or game | App |
| Category | Photography |
| Tags | Camera; Photography (pick from the Console list) |
| Contact email | hello@quietake.cam |
| Website | https://quietake.cam |
| Privacy policy URL | https://quietake.cam/app-privacy.html |
| Price | Free |
| Countries | United States (the policy says initial availability is the United States) |
| Contains ads | No |
| In-app purchases | No |

### Graphics

Made on 2026-12-14 into `build/store-artwork/`, which git ignores. They are local drafts for the
owner to look at and upload; none is committed or published. Review item R81 (owner approves
images for the website) covers the same pictures.

| File | Size | How it was made |
| --- | --- | --- |
| `store-icon.png` | 512 x 512, 32-bit PNG | `rsvg-convert` from `assets/brand/quietake.svg`, then `tool/store_icon.go`, the same two steps as `tool/export_brand.py`. |
| `feature-graphic.png` | 1024 x 500, 24-bit PNG | The SVG template in `tool/export_brand.py`. Byte-identical to `website/social.png`. |
| `screenshots/01-camera.png` to `08-locked-camera.png` | 1080 x 1920, 24-bit PNG | See below. |
| `screenshots/extra-welcome.png` | 1080 x 1920 | A ninth shot of the Setup welcome step; Play takes at most eight. |

The eight screenshots, in upload order: camera, library, viewer, lock screen, recovery key,
share dialog, Settings (Privacy and access), locked camera.

How the screenshots were taken: a profile build (`cam.quietake.app.dev`, no debug banner) of
commit `215a39c` on the `quietake` emulator (Android 13), with the display set to 1080 x 1920
because Play refuses a screenshot whose long side is more than twice its short side, the emulated
camera cutout off and the status bar in demo mode. The app blocks `adb` screenshots as intended;
the pictures come from the emulator's own host-side capture (`adb emu screenrecord screenshot`).
`tool/export_brand.py` was not run as a whole, because it also rewrites the app icons and needs a
`release/` folder that is not in this repository.

All content is synthetic: a throwaway vault, nine landscape drawings generated from code and
imported through "Choose folder", and the emulator's built-in 3D room as the camera picture. The
recovery key in shot 05 belongs to that vault, which was erased afterwards. The emulator's
display size, cutout and status bar were restored and the development app's data was cleared.

Limits and things seen while driving the app:

- The pictures are from an emulator, not a phone, and show English only.
- The television in the camera shots shows the emulator's checkerboard test pattern.
- Shot 05 at this height cuts the "I saved it" button at the bottom edge (the page scrolls), and
  the 21 words wrap unevenly, two or three to a line.
- After closing the locked camera, the lock screen showed white status bar icons on its light
  background until the next screen. Seen once, not investigated.
- "Choose folder" was driven through the real system folder picker for the first time: the app
  locked while the picker was open, and after unlock the Import screen reported "9 imported."

## App content declarations

| Declaration | Draft answer | Reason |
| --- | --- | --- |
| Privacy policy | https://quietake.cam/app-privacy.html | Published and also in the app before setup. |
| Ads | No ads | No ad SDK in `pubspec.yaml` or `android/app/build.gradle.kts`. |
| App access | All functionality is available without special access | There is no account. The reviewer creates a vault with any passcode on first run. Add the note below. |
| Target audience | 18 and over only | The policy states adults aged 18 and older. |
| News app | No | |
| Government app | No | |
| Financial features | None | |
| Health features | None | |
| Advertising ID | Does not use an advertising ID | The debug merged manifest of 2026-11-18 has no `AD_ID` permission. The release merged manifest was not checked; check it on the signed bundle. |
| Foreground service | None declared | The manifest removes `FOREGROUND_SERVICE`; `tool/check_bundle.py` enforces it. |
| Photo and video permissions | Not applicable | The app requests no `READ_MEDIA_*` permission; imports use the system Files picker. |

App access note for the reviewer:

```
No account or login. On first launch choose "Create a new vault", enter any passcode of your choice, and confirm the recovery key by typing the word the app asks for. Backup and casting are optional and need the reviewer's own WebDAV server or Cast receiver; all other features work offline.
```

### Content rating questionnaire

Choose the category for utility or productivity apps (the Console wording varies). Draft answers:
no violence, sexual content, profanity, drugs, gambling or user-to-user communication; the app
does not share the user's location; it does not let users buy digital goods. Users can share
their own media through the system share sheet to apps they choose. That is not user-generated
content shown to other Quietake users, because the app has no feed, profiles or messaging.

## Data safety form

### What leaves the phone

| Flow | Leaves the phone? | Declared? | Reason |
| --- | --- | --- | --- |
| Captures, names, tags, passcode, recovery key | No | No | Processed and stored on the device only. |
| Biometrics | No | No | The operating system does the check; the app gets no fingerprint or face data. |
| WebDAV backup of encrypted files | Yes, to the user's own server | No | End-to-end encrypted: neither the developer nor the server can read it. The developer never receives it. |
| WebDAV server address and credentials | Yes, to the user's own server | No | Sent only to the server the user configured. The developer never receives them. Same reasoning as Google's FAQ entry about uploads to the user's own cloud storage. |
| Share sheet copies and encrypted bundles | Yes, to an app the user picks | No | A specific user-initiated action; the developer receives nothing. |
| Encrypted ZIP saved through the Files picker | User's choice of location | No | User-initiated; the developer receives nothing. |
| Cast media stream to the chosen receiver | Yes, over the local network | No (owner, 2026-12-14) | Unencrypted local HTTP at the user's request. |
| Google Cast SDK logs | Yes, to Google | Yes | Google's definition of "collect" includes data an SDK sends to a third-party server. |

### Answers

1. Does your app collect or share any of the required user data types? **Yes**, because of the
   Google Cast SDK.
2. Is all of the user data collected by your app encrypted in transit? **Yes.** Google states
   that all data the Cast SDK transmits is encrypted in transit. This answer rests on the Cast
   stream decision below.
3. Do you provide a way for users to request that their data is deleted? **No.** Google states
   that neither developers nor users can delete the Cast SDK's data. The app has no other
   collected data to delete.
4. Account creation: the app does **not** let users create an account, so there is no account
   deletion URL to give.

Data types to select:

| Category | Data type | Collected | Shared | Processed ephemerally | Required or optional | Purpose |
| --- | --- | --- | --- | --- | --- | --- |
| App activity | App interactions | Yes | No | No | Required | Analytics |
| App info and performance | Diagnostics | Yes | No | No | Required | Analytics |

Reasons:

- App interactions: Google's disclosure tags the SDK's logs of discovery and session events as
  "App Activity".
- Diagnostics: the disclosure says the logs are used to monitor SDK performance and detect
  software defects, and include device, app and SDK metadata. The disclosure does not name a
  Play data type for this metadata; Diagnostics is the closest one.
- Shared is No: the SDK sends data to Google only, and Google states it is anonymous and not
  passed to other parties. Play does not count fully anonymized data as shared.
- Required, not optional: Google states that users cannot opt out, and the policy says the same.
- Not ephemeral: Google keeps the logs for a short but unstated time before aggregating them.
- Analytics is the only purpose: the data is not used for app functionality, advertising,
  personalization, fraud prevention or account management.

No other type is selected. In particular Photos, Videos, Voice or sound recordings, Files and
docs, Location, Personal info and Device or other IDs are not selected.

### Owner decisions

1. Cast media stream. Decided by the owner on 2026-12-14: reading A. Two readings were defensible:
   - A (drafted above): not declared. The stream goes to a receiver the user picked, at the
     user's request, and the developer receives nothing. The listing text and the policy both
     say the stream is unencrypted on the local network.
   - B (more cautious): declare Photos and Videos as collected, optional, for App functionality,
     processed ephemerally, and answer **No** to "encrypted in transit". The store page would
     then show that data is not encrypted in transit and that the app collects photos and videos,
     which describes casting accurately but reads as if the publisher receives the user's media.
   A was chosen because the listing itself states the unencrypted stream in plain words.
2. Device or other IDs. Google's disclosure says the logs hold "mobile device information" and
   also that they contain no identifier that can be traced to a user. Drafted as not selected.
   Selecting it would be the cautious choice if you do not want to rely on Google's wording.
3. The disclosure covers only the latest Cast SDK. The app pins
   `play-services-cast-framework:23.0.0`. Read the disclosure again whenever that version changes.

## Not verified

- Play Console itself: its current question wording, limits and any questions added since the
  help pages were written.
- The release merged manifest and the signed bundle (advertising ID permission, final permission
  list). Only a debug merged manifest from 2026-11-18 was read.
- Whether this developer account must run a closed test with 12 testers for 14 days before
  production. That rule applies to personal accounts created after November 2023.
