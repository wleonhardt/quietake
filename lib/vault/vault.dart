import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sodium/sodium_sumo.dart';

import '../crypto/pending_crypto.dart';
import '../crypto/vault_crypto.dart';
import '../library/private_catalog.dart';
import 'file_name.dart';

/// The vault has dropped its key behind the lock screen (review item R90).
class VaultLockedException implements Exception {
  const VaultLockedException();
  @override
  String toString() => 'The vault is locked';
}

class PhotoTooLargeException extends FormatException {
  const PhotoTooLargeException()
    : super('Photo too large to preview. Share a copy to open it elsewhere.');
}

/// The on-device vault: a master key and a directory
/// of `.shtr` containers in the app's private documents folder.
class Vault {
  Vault(this.crypto, SecureKey masterKey, this.dir) : _masterKey = masterKey {
    _keyTag = _tag(masterKey);
  }

  static const maxPhotoBytes = 32 * 1024 * 1024;

  final VaultCrypto crypto;
  SecureKey? _masterKey;
  final Directory dir;
  late final catalog = PrivateCatalog(this);

  /// Recognises the vault's key while the key itself is gone: a keyed hash
  /// under a random key that never leaves this object.
  late final SecureKey _tagKey = crypto.sodium.secureRandom(32);
  late final Uint8List _keyTag;

  Uint8List _tag(SecureKey key) => key.runUnlockedSync(
    (bytes) => crypto.sodium.crypto.genericHash(message: bytes, key: _tagKey),
  );

  SecureKey get _key => _disposed
      ? (throw const VaultLockedException())
      : _masterKey ?? (throw const VaultLockedException());

  var _disposed = false;

  bool get hasKey => _masterKey != null;

  var _busy = 0;
  Completer<void>? _idle;

  void _enter() => _busy++;

  void _leave() {
    if (--_busy == 0) {
      if (_disposed) _free();
      _idle?.complete();
      _idle = null;
    }
  }

  /// Keeps the key while [work] runs. Saves, imports and backups that take
  /// several steps wrap all of them, so a lock cannot drop the key half way.
  Future<T> whileBusy<T>(Future<T> Function() work) async {
    _enter();
    try {
      return await work();
    } finally {
      _leave();
    }
  }

  /// Keeps the key until the returned function is called, for work that has
  /// no single future, such as a running recording.
  void Function() hold() {
    _enter();
    var held = true;
    return () {
      if (held) {
        held = false;
        _leave();
      }
    };
  }

  /// Runs [work] with the master key and keeps the key until it ends. For
  /// key material that is sealed under the master key itself.
  Future<T> withKey<T>(Future<T> Function(SecureKey key) work) =>
      whileBusy(() => work(_key));

  /// Completes when nothing holds the key in use.
  Future<void> get idle =>
      _busy == 0 ? Future.value() : (_idle ??= Completer<void>()).future;

  /// Frees the master key unless work is running. Disposing a key that a
  /// running operation still reads would be a use after free.
  bool dropKey() {
    if (_disposed) return true;
    if (_busy != 0) return false;
    _masterKey?.dispose();
    _masterKey = null;
    return true;
  }

  /// Takes ownership of [key]. A key that is not this vault's is disposed and
  /// refused.
  bool takeKey(SecureKey key) {
    if (_disposed) {
      key.dispose();
      return false;
    }
    final current = _masterKey;
    if (identical(key, current)) return true;
    if (!matchesKey(key)) {
      key.dispose();
      return false;
    }
    if (current != null) {
      key.dispose();
    } else {
      _masterKey = key;
    }
    return true;
  }

  /// Encrypts in-memory metadata without a plaintext file. Callers serialize
  /// writes to each destination; interrupted siblings are never authoritative.
  Future<void> writeMetadata(File out, List<int> bytes) => whileBusy(() async {
    final key = _key;
    final staging = File('${out.path}.part');
    final sink = staging.openWrite();
    try {
      await sink.addStream(crypto.encrypt(Stream.value(bytes), key));
      await sink.flush();
      await sink.close();
      await _publish(staging, out);
    } finally {
      try {
        await sink.close();
      } catch (_) {}
      if (await staging.exists()) await staging.delete();
    }
  });

  /// Durable replace: fsync the staged bytes, then rename over [out]. An
  /// IOSink flush alone only hands data to the OS, so power loss after the
  /// rename could still roll the file back.
  Future<File> _publish(File staging, File out) async {
    final handle = await staging.open(mode: FileMode.append);
    try {
      await handle.flush();
    } finally {
      await handle.close();
    }
    return staging.rename(out.path);
  }

  /// Containers live under `<documents>/vault`.
  static Future<Directory> defaultDir() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory('${docs.path}/vault')..createSync(recursive: true);
  }

  /// Encrypts [plain] into the vault and deletes the plaintext.
  Future<File> ingest(File plain, {required String extension}) async {
    final id = DateTime.now().toUtc().toIso8601String().replaceAll(':', '-');
    return ingestAs(plain, '$id.$extension');
  }

  /// Like [ingest] with an explicit plaintext name (`stem.ext`).
  Future<File> ingestAs(File plain, String name) async {
    final out = File('${dir.path}/${checkedFileName(name)}.shtr');
    try {
      if (await out.exists()) {
        // Timestamp names can collide within one millisecond; never replace.
        throw FileSystemException('Capture name already exists', out.path);
      }
      return await encryptFile(plain, out);
    } finally {
      if (await plain.exists()) await plain.delete();
    }
  }

  /// Atomically writes a container without taking ownership of its source.
  /// Capture finalization retains that source until durable publication succeeds.
  Future<File> encryptFile(File plain, File out) => whileBusy(() async {
    final key = _key;
    final staging = File('${out.path}.part');
    try {
      if (await plain.length() == 0) {
        throw const FormatException('Camera returned an empty capture');
      }
      await crypto.encryptFile(plain, staging, key);
      return await _publish(staging, out);
    } finally {
      if (await staging.exists()) await staging.delete();
    }
  });

  /// Binds recovery to this live session without exporting either key.
  bool matchesKey(SecureKey candidate) {
    if (_disposed) return false;
    if (identical(candidate, _masterKey)) return true;
    return crypto.sodium.memcmp(_tag(candidate), _keyTag);
  }

  /// Plaintext bytes of [container], held in memory. Photos only.
  Future<Uint8List> readAll(File container) async {
    final b = BytesBuilder(copy: false);
    await for (final c in read(container)) {
      if (b.length + c.length > maxPhotoBytes) {
        throw const PhotoTooLargeException();
      }
      b.add(c);
    }
    return b.takeBytes();
  }

  Future<List<File>> list() async {
    final deleted = await deletedNames();
    final trashed = (await trashedAt()).keys.toSet();
    final files = await dir
        .list()
        .where(
          (e) =>
              e is File &&
              (e.path.endsWith('.shtr') || e.path.endsWith('.shtr.part')),
        )
        .cast<File>()
        .toList();
    for (final file in files) {
      var name = file.uri.pathSegments.last;
      if (name.endsWith('.part')) name = name.substring(0, name.length - 5);
      if (deleted.contains(name)) await delete(File('${dir.path}/$name'));
    }
    files.removeWhere(
      (f) =>
          f.path.endsWith('.part') ||
          deleted.contains(f.uri.pathSegments.last) ||
          trashed.contains(f.uri.pathSegments.last),
    );
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  Directory get _deletions => Directory('${dir.path}/.deletions');

  /// Local-only, durable decisions. Sync must not infer deletion from absence.
  Future<Set<String>> deletedNames() async {
    if (!await _deletions.exists()) return {};
    final names = await _deletions
        .list()
        .where((e) => e is File && e.path.endsWith('.del'))
        .map((e) => e.uri.pathSegments.last)
        .toList();
    return names
        .map((name) => '${name.substring(0, name.length - 4)}.shtr')
        .toSet();
  }

  Directory get _trash => Directory('${dir.path}/.trash');

  /// How long a trashed capture stays before it is deleted for good.
  static const trashKeep = Duration(days: 30);

  /// Container names in Recently deleted and when each was trashed. The bytes
  /// stay where they are; only the marker hides the capture.
  Future<Map<String, DateTime>> trashedAt() async {
    if (!await _trash.exists()) return {};
    final result = <String, DateTime>{};
    await for (final entry in _trash.list()) {
      if (entry is! File || !entry.path.endsWith('.at')) continue;
      final base = entry.uri.pathSegments.last;
      try {
        // Not readAsString: it reports broken bytes as a file system error.
        result['${base.substring(0, base.length - 3)}.shtr'] = DateTime.parse(
          utf8.decode(await entry.readAsBytes()),
        );
      } on FormatException {
        // An unreadable marker counts as just trashed so it cannot expire early.
        result['${base.substring(0, base.length - 3)}.shtr'] = DateTime.now();
      } on PathNotFoundException {
        // Restored or deleted since the listing.
      }
    }
    return result;
  }

  File _trashMarker(String name) =>
      File('${_trash.path}/${name.substring(0, name.length - 5)}.at');

  Directory get _thumbs => Directory('${dir.path}/.thumbs');

  File _thumbnail(String name) => File('${_thumbs.path}/$name.thumb');

  /// The stored preview of [container] (decision 045), or null when there is
  /// none or it cannot be read; the caller then builds and stores it again.
  Future<Uint8List?> readThumbnail(File container) async {
    final file = _thumbnail(_containerName(container));
    if (!await file.exists()) return null;
    try {
      return await readAll(file);
    } catch (_) {
      return null;
    }
  }

  /// Stores [bytes] as the encrypted preview of [container]. A cache: it is
  /// never synced or backed up, and it is deleted with the capture.
  Future<void> writeThumbnail(File container, List<int> bytes) async {
    final file = _thumbnail(_containerName(container));
    await _thumbs.create(recursive: true);
    await writeMetadata(file, bytes);
    // A capture deleted while its preview was built must not leave one behind.
    if (!await container.exists()) await _deleteIfPresent(file);
  }

  /// Sync, a preview and the viewer may finish the same authorized unlink
  /// concurrently.
  Future<void> _deleteIfPresent(File file) async {
    try {
      await file.delete();
    } on PathNotFoundException {
      // Already gone.
    }
  }

  String _containerName(File container) {
    final name = checkedFileName(container.uri.pathSegments.last);
    if (container.absolute.parent.uri.normalizePath() !=
            dir.absolute.uri.normalizePath() ||
        !name.endsWith('.shtr')) {
      throw const FormatException('Expected a container in this vault');
    }
    return name;
  }

  /// Hides [container] from the library for [trashKeep]. Nothing is unlinked and
  /// no deletion is journaled, so sync keeps the NAS copy.
  Future<void> trash(File container, {DateTime? at}) async {
    final name = _containerName(container);
    if (!await container.exists()) {
      throw const FormatException('Capture not found');
    }
    await _trash.create(recursive: true);
    final pending = await _trash.createTemp('.pending-');
    try {
      final staged = await File('${pending.path}/marker').writeAsString(
        (at ?? DateTime.now()).toUtc().toIso8601String(),
        flush: true,
      );
      await staged.rename(_trashMarker(name).path);
    } finally {
      await pending.delete(recursive: true);
    }
  }

  /// Returns a trashed capture to the library.
  Future<void> restore(File container) async {
    await _deleteIfPresent(_trashMarker(_containerName(container)));
  }

  /// Permanently deletes trashed captures older than [keep]. Returns how many.
  Future<int> purgeTrash({Duration keep = trashKeep, DateTime? now}) async {
    final cutoff = (now ?? DateTime.now()).subtract(keep);
    var purged = 0;
    for (final entry in (await trashedAt()).entries) {
      if (entry.value.isAfter(cutoff)) continue;
      await delete(File('${dir.path}/${entry.key}'));
      purged++;
    }
    return purged;
  }

  /// Removes the encrypted staging files of saves that a killed app never
  /// finished. Only for a vault that is just being opened: nothing else may be
  /// writing yet.
  Future<void> clearStaging() async {
    for (final folder in [dir, _thumbs]) {
      if (!await folder.exists()) continue;
      await for (final entry in folder.list(followLinks: false)) {
        if (entry is File && entry.path.endsWith('.part')) {
          await _deleteIfPresent(entry);
        }
      }
    }
  }

  /// Commits the deletion decision before removing bytes, so crashes can retry.
  Future<void> delete(File container) async {
    final name = _containerName(container);
    final marker = File(
      '${_deletions.path}/${name.substring(0, name.length - 5)}.del',
    );
    if (!await marker.exists()) {
      await _deletions.create(recursive: true);
      final pending = await _deletions.createTemp('.pending-');
      try {
        final staged = await File('${pending.path}/marker')
            .writeAsBytes([], flush: true);
        await staged.rename(marker.path);
      } finally {
        await pending.delete(recursive: true);
      }
    }
    for (final file in [
      container,
      File('${container.path}.part'),
      _thumbnail(name),
      // The deletion is journaled, so a trash marker is no longer needed.
      _trashMarker(name),
    ]) {
      await _deleteIfPresent(file);
    }
  }

  /// Turns a sealed capture into a container under this vault's key.
  Future<void> publishPending(
    PendingCrypto pending,
    File sealed,
    File out,
    Uint8List publicKey,
    SecureKey secretKey,
  ) =>
      whileBusy(() => pending.publish(sealed, out, publicKey, secretKey, _key));

  /// Exposed for tests that build containers with a custom chunk size.
  @visibleForTesting
  SecureKey get masterKeyForTests => _key;

  /// Nothing new starts after this. Keys are freed at once when the vault is
  /// idle, and otherwise when the running work ends: that work still reads
  /// the key, and freeing it earlier would be a use after free.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_busy == 0) _free();
  }

  void _free() {
    _masterKey?.dispose();
    _masterKey = null;
    _tagKey.dispose();
  }

  /// The master key only opens the container header, so the vault counts as
  /// busy until the first plaintext arrives and no longer.
  Stream<List<int>> read(File container) async* {
    final key = _key;
    _enter();
    var counted = true;
    void release() {
      if (counted) {
        counted = false;
        _leave();
      }
    }

    try {
      await for (final chunk in crypto.decrypt(container.openRead(), key)) {
        release();
        yield chunk;
      }
    } finally {
      release();
    }
  }
}
