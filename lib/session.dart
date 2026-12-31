import 'dart:async';
import 'dart:io';

import 'package:sodium/sodium_sumo.dart';

import 'camera/locked_capture_store.dart';
import 'cast/cast_backend.dart';
import 'cast/cast_controller.dart';
import 'crypto/pending_crypto.dart';
import 'crypto/vault_crypto.dart';
import 'gallery/preview.dart';
import 'media/media_server.dart';
import 'sync/sync_controller.dart';
import 'vault/master_key_store.dart';
import 'vault/pending_key_store.dart';
import 'vault/vault.dart';

/// Everything that exists only while the vault is unlocked.
class Session {
  Session({
    required this.vault,
    required this.server,
    required this.cast,
    required this.store,
    // Decision 026: new NAS uploads get random file names. Device tests that
    // read capture names on a fake server turn this off.
    bool randomRemoteNames = true,
    Future<int>? lockedPublished,
    Future<LockedPublication>? lockedPublication,
  }) : _locked =
           lockedPublication ??
           (lockedPublished ?? Future.value(0)).then(
             (count) => (published: count, failed: 0),
           ),
       sync = SyncController(vault, useRandomNames: randomRemoteNames) {
    vault.catalog.addListener(_catalogChanged);
    _locked = _locked.then(_published);
  }

  /// A lock screen capture that reached the library is backed up at once. The
  /// end of that sync also makes an open library read the vault again.
  LockedPublication _published(LockedPublication result) {
    if (result.published > 0) unawaited(sync.sync());
    return result;
  }

  void _catalogChanged() {
    // Only committed edits need another pass. Restore/load notify the UI too;
    // the catalog distinguishes edits through its revision counter.
    if (_catalogRevision != vault.catalog.revision) {
      _catalogRevision = vault.catalog.revision;
      sync.sync();
    }
  }

  int _catalogRevision = 0;

  final Vault vault;
  final MediaServer server;
  final CastController cast;
  final MasterKeyStore store;
  final SyncController sync;

  /// What became of the captures taken on the lock screen camera at the last
  /// unlock (decision 028). Never shown while locked.
  Future<LockedPublication> _locked;
  var _lockedTaken = false;

  /// The count once per unlock, so a rebuilt screen does not repeat the notice.
  Future<int> takeLockedPublished() {
    if (_lockedTaken) return Future.value(0);
    _lockedTaken = true;
    return _locked.then((result) => result.published);
  }

  /// How many lock screen captures the last unlock could not publish. They
  /// stay sealed and the next unlock tries again.
  Future<int> get lockedFailed => _locked.then((result) => result.failed);

  /// Decrypted thumbnails, bounded and cleared on every lock (decision 040).
  late final previews = PreviewCache(
    (item) => loadPreview(vault, server, item),
  );

  /// Entering the lock gate ends the cast session, which closes the LAN server
  /// and revokes its tokens, and drops decrypted previews from memory.
  Future<void> lock() async {
    previews.suspend();
    await cast.stop();
  }

  /// Behind the lock screen the vault gives up its master key once nothing
  /// is saving, importing or syncing (review item R90). The screens stay; the
  /// key comes back through [unlock]. [stillLocked] ends the wait after an
  /// unlock.
  Future<void> dropKeyWhenIdle(bool Function() stillLocked) async {
    while (stillLocked() && vault.hasKey) {
      await vault.idle;
      if (stillLocked() && vault.dropKey()) previews.clear();
    }
  }

  /// Gives the vault its key back and owns [key] from here on. False when the
  /// key is not this vault's; it is disposed.
  bool unlock(SecureKey key) {
    final had = vault.hasKey;
    if (!vault.takeKey(key)) return false;
    // A preview that failed to load without the key must not stay cached.
    if (!had) previews.clear();
    previews.resume();
    // A process can outlive the 30 days, so expiry is not left to a restart.
    unawaited(vault.purgeTrash().then((_) {}, onError: (Object _) {}));
    // Captures taken on the lock screen camera during this lock. One pass at
    // a time; a count nobody has shown yet is carried over.
    final carried = !_lockedTaken;
    _locked = _locked.then((before) async {
      final now = _published(await _publishLocked(store, vault));
      return (
        published: now.published + (carried ? before.published : 0),
        failed: now.failed,
      );
    });
    _lockedTaken = false;
    return true;
  }

  Future<void> close() async {
    await cast.stop();
    cast.dispose();
    previews.dispose();
    await server.close();
    await sync.close();
    vault.catalog.removeListener(_catalogChanged);
    await vault.catalog.close();
    vault.dispose();
  }

  /// Owns [key] from here on: a failure before the session exists disposes it.
  static Future<Session> start(
    MasterKeyStore store,
    SecureKey key,
    CastBackend backend, {
    Directory? vaultDir,
  }) async {
    Vault? vault;
    try {
      vault = Vault(
        VaultCrypto(store.sodium),
        key,
        vaultDir ?? await Vault.defaultDir(),
      );
      try {
        // Captures past their 30 days go now. A failure retries next unlock.
        await vault.purgeTrash();
        await vault.clearStaging();
      } catch (_) {}
      // Key pair and publication of captures taken while locked (decision
      // 028). Not awaited so unlock never waits for it; a failure leaves the
      // work for the next unlock.
      final published = _publishLocked(store, vault);
      return Session(
        vault: vault,
        server: await MediaServer.start(vault),
        cast: CastController(vault, backend),
        store: store,
        lockedPublication: published,
      );
    } catch (_) {
      (vault?.dispose ?? key.dispose)();
      rethrow;
    }
  }

  /// The vault keeps its key for the whole pass. A pass that cannot run
  /// counts every waiting capture as failed.
  static Future<LockedPublication> _publishLocked(
    MasterKeyStore store,
    Vault vault,
  ) async {
    final locked = LockedCaptureStore(PendingCrypto(store.sodium), vault.dir);
    try {
      return await vault.withKey((key) async {
        final keys = PendingKeyStore(store.sodium, store.dir);
        await keys.ensure(key);
        if (await locked.count() == 0) return (published: 0, failed: 0);
        final publicKey = await keys.publicKey();
        if (publicKey == null) throw const FormatException('no pending key');
        final secret = await keys.secretKey(key);
        try {
          return await locked.publishAll(vault, publicKey, secret);
        } finally {
          secret.dispose();
        }
      });
    } catch (_) {
      try {
        return (published: 0, failed: await locked.count());
      } catch (_) {
        return (published: 0, failed: 0);
      }
    }
  }
}

/// Lock screen captures that reached the library and those still sealed.
typedef LockedPublication = ({int published, int failed});
