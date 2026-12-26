import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quietake/crypto/vault_crypto.dart';
import 'package:quietake/sync/sync_service.dart';
import 'package:quietake/sync/webdav_client.dart';
import 'package:quietake/vault/vault.dart';
import 'package:sodium/sodium_sumo.dart';

import '../test_support/fake_webdav_server.dart';

void main() {
  late Directory dir;
  late Vault vault;
  late FakeWebDavServer server;
  late WebDavClient dav;
  late SyncService sync;

  setUp(() async {
    final sodium = await SodiumSumoInit.init();
    final crypto = VaultCrypto(sodium);
    dir = await Directory.systemTemp.createTemp('quietake-sync');
    vault = Vault(
      crypto,
      crypto.generateMasterKey(),
      Directory('${dir.path}/vault')..createSync(),
    );
    server = await FakeWebDavServer.start();
    dav = WebDavClient(
      base: server.url,
      username: 'vaultapp',
      password: 'secret',
    );
    sync = SyncService(vault, dav);
  });

  tearDown(() async {
    dav.close();
    await server.close();
    await dir.delete(recursive: true);
  });

  Future<File> addLocal(String name, int size) async {
    final plain = File('${dir.path}/$name')..writeAsBytesSync(Uint8List(size));
    return vault.ingestAs(plain, name);
  }

  test(
    'empty vault sync establishes authenticated recovery ownership',
    () async {
      await sync.sync();
      expect(server.files.keys, contains('quietake.catalog'));
      await vault.catalog.validate(vault.catalog.file);
      expect(sync.authenticatedCatalogHash, isNotNull);
    },
  );

  test('first sync creates the collection and pushes everything', () async {
    await addLocal('a.jpg', 1000);
    await addLocal('b.mp4', 5000);
    final r = await sync.sync();
    expect(r.pushed, 2);
    expect(r.pulled, 0);
    expect(server.files.keys.toSet(), {
      'a.jpg.shtr',
      'b.mp4.shtr',
      'quietake.catalog',
    });
    expect(server.log.first, 'MKCOL /vault/');
    expect(sync.confirmedMedia, {'a.jpg.shtr', 'b.mp4.shtr'});
  });

  test(
    'foreground receipts exclude captures arriving after enumeration',
    () async {
      await addLocal('first.jpg', 1000);
      var added = false;
      server.beforeRequest = (request) async {
        if (!added && request.method == 'PUT') {
          added = true;
          await addLocal('late.jpg', 1000);
        }
      };
      await sync.sync();
      expect(sync.confirmedMedia, {'first.jpg.shtr'});
      expect(server.files.containsKey('late.jpg.shtr'), isFalse);
      expect(await vault.list(), hasLength(2));
    },
  );

  test('second sync is a no-op', () async {
    await addLocal('a.jpg', 1000);
    await sync.sync();
    final before = server.log.length;
    final r = await sync.sync();
    expect(r.pushed, 0);
    expect(r.pulled, 0);
    expect(
      server.log.sublist(before).where((l) => l.startsWith('PUT')),
      isEmpty,
    );
  });

  test('pulls what only the share has, bytes intact', () async {
    final local = await addLocal('a.jpg', 1000);
    await sync.sync();
    final bytes = local.readAsBytesSync();
    await local.delete();
    final r = await sync.sync();
    expect(r.pulled, 1);
    expect(File('${vault.dir.path}/a.jpg.shtr').readAsBytesSync(), bytes);
    expect(
      Directory(vault.dir.path)
          .listSync()
          .where((e) => e.path.endsWith('.part')),
      isEmpty,
    );
  });

  test('wrapped-key-only remote media is never adopted', () async {
    final retained = await addLocal('retained.jpg', 1000);
    final missing = await addLocal('missing.jpg', 1000);
    await sync.sync();
    final original = await retained.readAsBytes();
    await missing.delete();
    server.files['missing.jpg.shtr'] = server.files['missing.jpg.shtr']!
        .sublist(0, 82);
    final remote = {
      for (final entry in server.files.entries)
        entry.key: Uint8List.fromList(entry.value),
    };
    server.log.clear();

    // The damaged file is skipped and reported; it must not stop the pass,
    // and it is neither adopted nor removed (owner, 2026-11-18).
    final report = await sync.sync();
    expect(report.skipped, 1);
    expect(report.toString(), contains('1 NAS file skipped'));
    expect(await missing.exists(), isFalse);
    expect(await retained.readAsBytes(), original);
    expect(server.files['missing.jpg.shtr'], remote['missing.jpg.shtr']);
    expect(server.files['retained.jpg.shtr'], remote['retained.jpg.shtr']);
    expect(server.log.where((line) => line.startsWith('DELETE ')), isEmpty);
    expect(sync.confirmedMedia, isNot(contains('missing.jpg.shtr')));
  });

  test(
    'a skipped server file does not stop other captures from syncing',
    () async {
      await addLocal('first.jpg', 1000);
      await sync.sync();
      server.files['foreign.jpg.shtr'] = List.filled(200, 7);
      await addLocal('second.jpg', 1000);
      final report = await sync.sync();
      expect(report.skipped, 1);
      expect(report.pushed, 1);
      expect(server.files.keys, contains('second.jpg.shtr'));
      expect(server.files['foreign.jpg.shtr'], List.filled(200, 7));
      expect(
        (await vault.list()).map((f) => f.uri.pathSegments.last),
        unorderedEquals(['first.jpg.shtr', 'second.jpg.shtr']),
      );
    },
  );

  test(
    'different-size remote copy is preserved instead of silently repaired',
    () async {
      final local = await addLocal('a.jpg', 1000);
      await sync.sync();
      final original = await local.readAsBytes();
      final partial = server.files['a.jpg.shtr']!.sublist(0, 100);
      server.files['a.jpg.shtr'] = partial;
      server.log.clear();
      final report = await sync.sync();
      expect(report.skipped, 1);
      expect(server.files['a.jpg.shtr'], partial);
      expect(await local.readAsBytes(), original);
      expect(
        server.log.where(
          (line) =>
              line.startsWith('DELETE ') ||
              line.contains('a.jpg.shtr') && line.startsWith('PUT '),
        ),
        isEmpty,
      );
      expect(sync.confirmedMedia, isNot(contains('a.jpg.shtr')));
    },
  );

  test('ignores foreign files on the share', () async {
    server.collectionExists = true;
    server.files['readme.txt'] = [1, 2, 3];
    final r = await sync.sync();
    expect(r.pulled, 0);
    expect(r.remoteTotal, 0);
  });

  test('never uploads partial downloads', () async {
    await File('${vault.dir.path}/clip.mp4.shtr.part').writeAsBytes([1]);
    await sync.sync();
    expect(server.files.keys.toSet(), {'quietake.catalog'});
  });

  test('literal percent escapes round trip without double decoding', () async {
    await addLocal('photo%20name.jpg', 10);
    await sync.sync();
    expect(
      (await dav.list()).where((e) => e.name.endsWith('.shtr')).single.name,
      'photo%20name.jpg.shtr',
    );
  });

  test('remote path separators are rejected before download', () async {
    server.collectionExists = true;
    server.files['../escape.shtr'] = [1, 2, 3];
    await expectLater(sync.sync(), throwsFormatException);
    expect(File('${dir.path}/escape.shtr').existsSync(), isFalse);
  });

  test('wrong password surfaces as WebDavException', () async {
    final bad = WebDavClient(
      base: server.url,
      username: 'vaultapp',
      password: 'nope',
    );
    await expectLater(
      SyncService(vault, bad).sync(),
      throwsA(isA<WebDavException>()),
    );
    bad.close();
  });

  test('names with odd characters round trip through URL encoding', () async {
    await addLocal('2026-10-17T13-09-35.687974Z.jpg', 10);
    await sync.sync();
    expect(
      (await dav.list()).where((e) => e.name.endsWith('.shtr')).single.name,
      '2026-10-17T13-09-35.687974Z.jpg.shtr',
    );
  });
}
