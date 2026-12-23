# Play store listing and Data safety draft

Status: the English listing text and the Data safety answers were approved by the owner on
2026-12-23, with "Device or other IDs" not selected. The listing is published in English only;
the translations below stay drafts and are not entered. The owner approved the artwork (store
icon, feature graphic, eight screenshots) the same day. Drafted 2026-12-14. Nothing here has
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

Draft translations into es, fr and de are in "Store listing translations" below. They need
native review like the in-app text.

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
  published policy said PNG copies are unchanged until 2026-12-23, when policy draft H
  (decision 030) was approved and published. The policy now agrees with this sentence once the
  branch that carries it is merged.
- "21 words": the owner decided on 2026-12-23 to keep the 21 EFF words.
- "off by default" for biometrics matches decision 043 part 1.
- The JPEG copy keeps its orientation field. "Lose their metadata" leaves that out for brevity;
  the policy states it exactly.

### Release notes for 1.0.0 (limit 500)

```
First public release.

If you used an earlier test build: after updating, Settings offers "Give files on the backup server random names". Older versions of Quietake cannot open a backup whose files have random names, so update Quietake on every phone before you use it.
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
  background until the next screen. Fixed on 2026-12-17: the lock screen now sets its own icon
  style.
- "Choose folder" was driven through the real system folder picker for the first time: the app
  locked while the picker was open, and after unlock the Import screen reported "9 imported."

## Store listing translations (drafts, not for 1.0.0)

The owner decided on 2026-12-23 to publish the listing in English only. Keep these for a later
release, after a native speaker has read them.

Translated on 2026-12-14 from the English text above, using the words the app itself uses in each
language (`lib/l10n/app_*.arb`, `android/app/src/main/res/values-*/strings.xml`). They are
machine drafts and need native review, like the in-app translations. If the English text changes,
change these too. The notes under the English text (policy draft H, 21 words) apply to all three.

### es-ES

App name (limit 30):

```
Quietake: cámara privada
```

Short description (limit 80):

```
Cámara con bóveda cifrada. Tus fotos y vídeos se quedan en tu teléfono.
```

Full description (limit 4000):

```
Quietake es una cámara que guarda lo que capturas en una bóveda cifrada dentro de la app. Las fotos y los vídeos no van a la galería del sistema, y no hay cuenta de Quietake ni nube de Quietake.

CAPTURA
• Las fotos y los vídeos se cifran en el teléfono y el archivo sin cifrar de la cámara se borra.
• Cuadrícula, temporizador, ráfaga, tocar para enfocar, bloqueo de enfoque y exposición, zoom y flash.
• Un botón Cámara en la pantalla de bloqueo y un mosaico de Ajustes rápidos hacen fotos con la bóveda bloqueada. Solo puedes verlas después de desbloquear.

GUARDA
• Un código de acceso protege la bóveda. El desbloqueo con huella o rostro es opcional y viene desactivado.
• Una clave de recuperación de 21 palabras abre tu bóveda si olvidas el código de acceso. Nadie puede restablecer el código por ti, así que guarda la clave en un lugar distinto del teléfono.
• Favoritos, etiquetas, portadas de etiquetas, búsqueda y vista por meses. Los nombres y las etiquetas también se cifran.
• Eliminados recientemente conserva una captura borrada durante 30 días. Puedes desactivarlo.
• Las capturas de pantalla, la grabación de pantalla y la vista previa en el selector de apps están bloqueadas.
• La app se bloquea cuando sales de ella y tras el tiempo de inactividad que elijas.
• Un icono gris opcional llamado Herramientas. Solo cambia la pantalla de inicio; la app sigue apareciendo en la lista de apps y en los ajustes del sistema.

COPIA DE SEGURIDAD EN TU PROPIO SERVIDOR
• Copia de seguridad opcional en un servidor WebDAV con HTTPS que tú eliges, por ejemplo un NAS en casa.
• Solo se suben archivos cifrados. El servidor ve el tamaño de los archivos y los datos de conexión, no tus imágenes.
• Comprobar copia de seguridad vuelve a leer las copias del servidor y las verifica.
• También puedes guardar un ZIP cifrado con el selector de archivos.
• Una herramienta de recuperación gratuita y de código abierto para ordenadores abre tu copia de seguridad con la clave de recuperación, sin la app.

COMPARTE A TU MANERA
• Compartir entrega a la app que elijas una copia sin cifrar. Las copias JPEG y PNG pierden sus metadatos de forma predeterminada. Las copias de vídeo no se modifican.
• Oculta partes de una foto con bloques opacos antes de compartirla.
• O comparte un paquete cifrado con una contraseña de un solo uso.
• Importa fotos y vídeos desde los archivos o la carpeta que selecciones. Los originales no se modifican.

LO QUE DEBES SABER ANTES DE INSTALAR
• Si pierdes el código de acceso y la clave de recuperación, tus capturas no se pueden recuperar.
• Desinstalar la app borra la bóveda del teléfono.
• Transmitir a un televisor envía los archivos seleccionados sin cifrar por tu red local hasta el receptor. Bloquear la app detiene la transmisión.
• La app incluye el SDK de Google Cast, que envía a Google registros anónimos de uso y de diagnóstico. No se puede desactivar. La política de privacidad lo explica.
• Quietake no ha pasado una auditoría de seguridad independiente.

Quietake es de código abierto con licencia MPL-2.0. El código fuente, el formato de archivo y el modelo de amenazas son públicos.

Para personas adultas de 18 años o más.

Sitio web: https://quietake.cam
Política de privacidad (en inglés): https://quietake.cam/app-privacy.html
Código fuente: https://github.com/wleonhardt/quietake
```

Release notes for 1.0.0 (limit 500):

```
Primera versión pública.

Si usaste una versión de prueba anterior: después de actualizar, Ajustes ofrece «Dar nombres aleatorios a los archivos del servidor». Las versiones anteriores de Quietake no pueden abrir una copia de seguridad cuyos archivos tienen nombres aleatorios, así que actualiza Quietake en todos tus teléfonos antes de usarlo.
```

### fr-FR

App name (limit 30):

```
Quietake, appareil photo privé
```

Short description (limit 80):

```
Appareil photo à coffre chiffré. Photos et vidéos restent sur votre téléphone.
```

Full description (limit 4000):

```
Quietake est un appareil photo qui conserve ce que vous capturez dans un coffre chiffré à l'intérieur de l'app. Les photos et les vidéos ne vont pas dans la galerie du système, et il n'y a ni compte Quietake ni cloud Quietake.

CAPTURER
• Les photos et les vidéos sont chiffrées sur le téléphone et le fichier non chiffré de l'appareil photo est supprimé.
• Grille, retardateur, rafale, mise au point au toucher, verrouillage de la mise au point et de l'exposition, zoom et flash.
• Un bouton Appareil photo sur l'écran de verrouillage et une tuile des Réglages rapides prennent des photos pendant que le coffre est verrouillé. Vous ne pouvez les voir qu'après le déverrouillage.

CONSERVER
• Un code d'accès protège le coffre. Le déverrouillage par empreinte ou visage est facultatif et désactivé par défaut.
• Une clé de récupération de 21 mots ouvre votre coffre si vous oubliez le code d'accès. Personne ne peut réinitialiser le code pour vous ; conservez donc la clé ailleurs que sur le téléphone.
• Favoris, étiquettes, couvertures d'étiquettes, recherche et vue par mois. Les noms et les étiquettes sont chiffrés eux aussi.
• Supprimés récemment conserve une capture supprimée pendant 30 jours. Vous pouvez désactiver cette fonction.
• Les captures d'écran, l'enregistrement de l'écran et l'aperçu dans le sélecteur d'apps sont bloqués.
• L'app se verrouille quand vous la quittez et après la durée d'inactivité que vous choisissez.
• Une icône grise facultative nommée Outils. Elle ne change que l'écran d'accueil ; l'app reste visible dans la liste des apps et dans les réglages du système.

SAUVEGARDER SUR VOTRE PROPRE SERVEUR
• Sauvegarde facultative sur un serveur WebDAV en HTTPS que vous choisissez, par exemple un NAS à la maison.
• Seuls des fichiers chiffrés sont envoyés. Le serveur voit la taille des fichiers et les informations de connexion, pas vos images.
• Vérifier la sauvegarde relit les copies du serveur et les contrôle.
• Vous pouvez aussi enregistrer un ZIP chiffré avec le sélecteur de fichiers.
• Un outil de récupération gratuit et open source pour ordinateur ouvre votre sauvegarde avec la clé de récupération, sans l'app.

PARTAGER À VOTRE FAÇON
• Le partage remet à l'app que vous choisissez une copie non chiffrée. Les copies JPEG et PNG perdent leurs métadonnées par défaut. Les copies de vidéos ne sont pas modifiées.
• Masquez des parties d'une photo avec des blocs opaques avant de la partager.
• Ou partagez un lot chiffré avec une phrase secrète à usage unique.
• Importez des photos et des vidéos depuis les fichiers ou le dossier que vous sélectionnez. Les originaux ne sont pas modifiés.

À SAVOIR AVANT D'INSTALLER
• Si vous perdez à la fois le code d'accès et la clé de récupération, vos captures ne peuvent pas être récupérées.
• Désinstaller l'app supprime le coffre du téléphone.
• La diffusion sur un téléviseur envoie les médias sélectionnés sans chiffrement sur votre réseau local jusqu'au récepteur. Verrouiller l'app arrête la diffusion.
• L'app inclut le SDK Google Cast, qui envoie à Google des journaux anonymes d'utilisation et de diagnostic. Cela ne peut pas être désactivé. La politique de confidentialité l'explique.
• Quietake n'a pas fait l'objet d'un audit de sécurité indépendant.

Quietake est open source sous licence MPL-2.0. Le code source, le format de fichier et le modèle de menaces sont publics.

Pour les adultes de 18 ans et plus.

Site web : https://quietake.cam
Politique de confidentialité (en anglais) : https://quietake.cam/app-privacy.html
Code source : https://github.com/wleonhardt/quietake
```

Release notes for 1.0.0 (limit 500):

```
Première version publique.

Si vous avez utilisé une version de test antérieure : après la mise à jour, Réglages propose « Donner des noms aléatoires aux fichiers du serveur ». Les versions antérieures de Quietake ne peuvent pas ouvrir une sauvegarde dont les fichiers portent des noms aléatoires ; mettez donc Quietake à jour sur tous vos téléphones avant de l'utiliser.
```

### de-DE

App name (limit 30):

```
Quietake: Private Kamera
```

Short description (limit 80):

```
Kamera mit verschlüsseltem Tresor. Fotos und Videos bleiben auf Ihrem Telefon.
```

Full description (limit 4000):

```
Quietake ist eine Kamera, die Ihre Aufnahmen in einem verschlüsselten Tresor innerhalb der App aufbewahrt. Fotos und Videos gelangen nicht in die Galerie des Systems, und es gibt weder ein Quietake-Konto noch eine Quietake-Cloud.

AUFNEHMEN
• Fotos und Videos werden auf dem Telefon verschlüsselt, und die unverschlüsselte Kameradatei wird gelöscht.
• Raster, Selbstauslöser, Serienaufnahme, Tippen zum Fokussieren, Fokus- und Belichtungssperre, Zoom und Blitz.
• Eine Kamera-Taste auf dem Sperrbildschirm und eine Kachel in den Schnelleinstellungen nehmen Fotos auf, während der Tresor gesperrt ist. Ansehen können Sie sie erst nach dem Entsperren.

AUFBEWAHREN
• Ein Zugangscode schützt den Tresor. Das Entsperren mit Fingerabdruck oder Gesicht ist optional und anfangs ausgeschaltet.
• Ein Wiederherstellungsschlüssel aus 21 Wörtern öffnet Ihren Tresor, wenn Sie den Zugangscode vergessen. Niemand kann den Code für Sie zurücksetzen. Bewahren Sie den Schlüssel deshalb an einem anderen Ort als dem Telefon auf.
• Favoriten, Tags, Tag-Titelbilder, Suche und Monatsansicht. Auch Namen und Tags sind verschlüsselt.
• Zuletzt gelöscht behält eine gelöschte Aufnahme 30 Tage lang. Sie können das ausschalten.
• Screenshots, Bildschirmaufzeichnung und die Vorschau in der App-Übersicht sind gesperrt.
• Die App sperrt sich, wenn Sie sie verlassen, und nach einer Inaktivitätszeit, die Sie wählen.
• Ein optionales graues Symbol mit dem Namen Werkzeuge. Es ändert nur den Startbildschirm; die App bleibt in der App-Liste und in den Systemeinstellungen sichtbar.

BACKUP AUF IHREM EIGENEN SERVER
• Optionales Backup auf einem WebDAV-Server mit HTTPS, den Sie wählen, zum Beispiel einem NAS zu Hause.
• Es werden nur verschlüsselte Dateien hochgeladen. Der Server sieht Dateigrößen und Verbindungsdaten, nicht Ihre Bilder.
• Backup prüfen liest die Kopien auf dem Server zurück und prüft sie.
• Sie können auch eine verschlüsselte ZIP-Datei über die Dateiauswahl speichern.
• Ein kostenloses, quelloffenes Wiederherstellungswerkzeug für Computer öffnet Ihr Backup mit dem Wiederherstellungsschlüssel, ohne die App.

TEILEN NACH IHREN REGELN
• Beim Teilen erhält die App, die Sie auswählen, eine unverschlüsselte Kopie. JPEG- und PNG-Kopien verlieren standardmäßig ihre Metadaten. Videokopien werden nicht verändert.
• Verbergen Sie Teile eines Fotos mit deckenden Blöcken, bevor Sie es teilen.
• Oder teilen Sie ein verschlüsseltes Paket mit einer einmaligen Passphrase.
• Importieren Sie Fotos und Videos aus Dateien oder einem Ordner, die Sie auswählen. Die Originale werden nicht verändert.

WAS SIE VOR DER INSTALLATION WISSEN SOLLTEN
• Wenn Sie sowohl den Zugangscode als auch den Wiederherstellungsschlüssel verlieren, können Ihre Aufnahmen nicht wiederhergestellt werden.
• Das Deinstallieren der App löscht den Tresor auf dem Telefon.
• Beim Übertragen auf einen Fernseher werden die ausgewählten Medien unverschlüsselt über Ihr lokales Netzwerk an den Empfänger gesendet. Das Sperren der App beendet die Übertragung.
• Die App enthält das Google Cast SDK, das anonyme Nutzungs- und Diagnoseprotokolle an Google sendet. Das lässt sich nicht ausschalten. Die Datenschutzerklärung erläutert es.
• Quietake wurde keiner unabhängigen Sicherheitsprüfung unterzogen.

Quietake ist quelloffen unter der Lizenz MPL-2.0. Quellcode, Dateiformat und Bedrohungsmodell sind öffentlich.

Für Erwachsene ab 18 Jahren.

Website: https://quietake.cam
Datenschutzerklärung (auf Englisch): https://quietake.cam/app-privacy.html
Quellcode: https://github.com/wleonhardt/quietake
```

Release notes for 1.0.0 (limit 500):

```
Erste öffentliche Version.

Falls Sie eine frühere Testversion verwendet haben: Nach dem Update bieten die Einstellungen „Server-Dateien zufällige Namen geben“ an. Ältere Versionen von Quietake können ein Backup, dessen Dateien zufällige Namen haben, nicht öffnen. Aktualisieren Sie Quietake deshalb auf allen Telefonen, bevor Sie die Funktion verwenden.
```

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
   also that they contain no identifier that can be traced to a user. Decided by the owner on
   2026-12-23: not selected.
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
