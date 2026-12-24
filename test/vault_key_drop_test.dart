import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quietake/crypto/vault_crypto.dart';
import 'package:quietake/vault/vault.dart';
import 'package:sodium/sodium_sumo.dart';

void main() {
  late SodiumSumo sodium;
  late VaultCrypto crypto;
  late Directory dir;
  late SecureKey key;
  late Vault vault;

  setUpAll(() async => sodium = await SodiumSumoInit.init());
  setUp(() async {
    crypto = VaultCrypto(sodium);
    dir = await Directory.systemTemp.createTemp('quietake-key-drop');
    key = crypto.generateMasterKey();
    vault = Vault(crypto, key.copy(), dir);
  });
  tearDown(() async {
    vault.dispose();
    key.dispose();
    await dir.delete(recursive: true);
  });

  Future<File> capture(String name, List<int> bytes) => vault.ingestAs(
    File('${dir.path}/$name.plain')..writeAsBytesSync(bytes),
    name,
  );

  test('a vault without its key refuses to read or write', () async {
    final file = await capture('a.jpg', [1, 2, 3]);
    expect(vault.dropKey(), isTrue);
    expect(vault.hasKey, isFalse);
    await expectLater(
      vault.readAll(file),
      throwsA(isA<VaultLockedException>()),
    );
    await expectLater(
      capture('b.jpg', [4]),
      throwsA(isA<VaultLockedException>()),
    );
    await expectLater(
      vault.writeMetadata(File('${dir.path}/m.shtr'), [1]),
      throwsA(isA<VaultLockedException>()),
    );
  });

  test('the same key opens the vault again', () async {
    final file = await capture('a.jpg', [1, 2, 3]);
    vault.dropKey();
    expect(vault.takeKey(key.copy()), isTrue);
    expect(vault.hasKey, isTrue);
    expect(await vault.readAll(file), [1, 2, 3]);
  });

  test('another key is refused while the vault still holds its own', () async {
    final file = await capture('a.jpg', [1, 2, 3]);
    expect(vault.takeKey(crypto.generateMasterKey()), isFalse);
    expect(vault.hasKey, isTrue);
    expect(await vault.readAll(file), [1, 2, 3]);
  });

  test('another key is refused and the vault stays closed', () async {
    vault.dropKey();
    expect(vault.takeKey(crypto.generateMasterKey()), isFalse);
    expect(vault.hasKey, isFalse);
  });

  test('a key is still recognised after the vault dropped its own', () {
    final other = crypto.generateMasterKey();
    addTearDown(other.dispose);
    vault.dropKey();
    expect(vault.matchesKey(key), isTrue);
    expect(vault.matchesKey(other), isFalse);
  });

  test('the key is not dropped while work is running', () async {
    final gate = Completer<void>();
    final work = vault.whileBusy(() => gate.future);
    var idle = false;
    unawaited(vault.idle.then((_) => idle = true));
    await Future<void>.delayed(Duration.zero);
    expect(vault.dropKey(), isFalse);
    expect(vault.hasKey, isTrue);
    expect(idle, isFalse);
    gate.complete();
    await work;
    await vault.idle;
    expect(vault.dropKey(), isTrue);
  });

  test('a read that has started finishes after the key is dropped', () async {
    final big = List<int>.generate(300000, (i) => i % 251);
    final file = await capture('big.jpg', big);
    final chunks = StreamIterator(vault.read(file));
    expect(await chunks.moveNext(), isTrue);
    final got = [...chunks.current];
    // The master key only opens the header; the rest uses the file's own key.
    await vault.idle;
    expect(vault.dropKey(), isTrue);
    while (await chunks.moveNext()) {
      got.addAll(chunks.current);
    }
    expect(got, big);
  });

  test('closing a busy vault lets the running read finish', () async {
    final big = List<int>.generate(300000, (i) => i % 251);
    final file = await capture('big.jpg', big);
    final read = vault.readAll(file);
    // Let the read start, then close the vault before its header is open.
    await Future<void>.delayed(Duration.zero);
    vault.dispose();
    expect(await read, big);
    await expectLater(
      vault.readAll(file),
      throwsA(isA<VaultLockedException>()),
    );
    expect(vault.matchesKey(key), isFalse);
  });

  test('a failed step does not leave the vault busy for ever', () async {
    await expectLater(
      vault.whileBusy<void>(() async => throw StateError('failed')),
      throwsStateError,
    );
    await vault.idle;
    expect(vault.dropKey(), isTrue);
  });
}
