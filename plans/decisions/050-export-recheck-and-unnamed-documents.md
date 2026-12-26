# 050 A backup export checks its inputs again, and a folder document without a name keeps the listing

Status: accepted as the default 2026-12-26 (the owner asked for the deferred findings P3 to P6
of the pre-rebuild review in `plans/review-fixes.md` to be fixed). Built.

## Problem

- P3: `PortableBackup.export` reads every container twice. The first read authenticates it and
  takes the digest for the manifest; the second is the ZIP worker copying it. A container
  replaced between the two gives a ZIP whose manifest does not match its content. The export
  reported success, and the fault showed only at restore or at "Check backup only".
- P6: the Android folder picker passed each document's display name to Dart as the provider
  returned it. A provider that returns no name for one document made the Dart side reject the
  whole folder.

## Decision

- After the ZIP worker ends, the export compares the size and the modification time of every
  input with what it saw before the digest. If either differs, the export fails with
  "A capture changed during the backup", the unfinished ZIP is deleted with the rest of the
  staging, and an existing file at the destination stays as it was. The person starts the
  export again.
- A document without a display name is listed under the last part of its document ID. The
  copy already reads the file type from the ID, so such a document is offered exactly when it
  can be copied. A document without an ID is left out, because nothing could copy it.

## What does not change

- The ZIP, the manifest and every container are written as before. A backup made before this
  change restores as before.
- The restore side still checks every entry against the manifest; this is an earlier second
  check, not a replacement.
- Folder import still reads only the chosen folder, read-only, and copies only into the app's
  own cache.

## Limits

- Size and modification time do not prove equal content. A replacement of the same size within
  the clock resolution of the file system is not seen by the export; the restore check still
  finds it. Hashing every input a third time would double the reading work of an export.
- No provider on the emulator returns a document without a name, and the real folder picker
  has still not been driven on a device (R63). The rule is covered by a JVM test of the
  function that builds a listing entry.
