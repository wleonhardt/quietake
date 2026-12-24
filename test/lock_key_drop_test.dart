import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quietake/camera/capture_screen.dart';
import 'package:quietake/cast/cast_controller.dart';
import 'package:quietake/crypto/vault_crypto.dart';
import 'package:quietake/keys.dart';
import 'package:quietake/lock/lock_screen.dart';
import 'package:quietake/main.dart';
import 'package:quietake/media/media_server.dart';
import 'package:quietake/session.dart';
import 'package:quietake/vault/master_key_store.dart';
import 'package:quietake/vault/vault.dart';
import 'package:sodium/sodium_sumo.dart';

import '../test_support/fake_authenticator.dart';
import '../test_support/fake_cast_backend.dart';

class _CachedStore extends MasterKeyStore {
  _CachedStore(SodiumSumo sodium, this.key)
    : super(sodium, Directory.systemTemp);
  final SecureKey key;
  @override
  Future<bool> get hasCachedKey async => true;
  @override
  Future<bool> get hasKeyfile async => true;
  @override
  Future<SecureKey?> cachedKey() async => key.copy();
}

/// A receiver whose disconnect call never returns.
class _SilentCast extends FakeCastBackend {
  @override
  Future<void> disconnect() => Completer<void>().future;
}

void main() {
  late SodiumSumo sodium;
  setUpAll(() async => sodium = await SodiumSumoInit.init());

  Future<({Session session, File capture})> boot(
    WidgetTester tester, {
    SecureKey? storeKey,
    FakeCastBackend? backend,
  }) async {
    final key = sodium.crypto.secretBox.keygen();
    late Directory dir;
    late Session session;
    late File capture;
    await tester.runAsync(() async {
      dir = await Directory.systemTemp.createTemp('quietake-lock-key');
      final vault = Vault(VaultCrypto(sodium), key.copy(), dir);
      session = Session(
        vault: vault,
        server: await MediaServer.start(vault),
        cast: CastController(vault, backend ?? FakeCastBackend()),
        store: _CachedStore(sodium, storeKey ?? key),
      );
      capture = await vault.ingestAs(
        File('${dir.path}/plain')..writeAsBytesSync([1, 2, 3]),
        'a.jpg',
      );
    });
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.runAsync(() async {
        // A sync started under the test clock never ends there, so closing
        // the whole session would wait for ever; release its parts instead.
        await session.server.close();
        session.cast.dispose();
        session.vault.dispose();
        await dir.delete(recursive: true);
      });
      key.dispose();
    });
    // A phone without cameras: the camera screen settles at once, so its
    // release on lock does not wait for a camera that never opens.
    const camera = MethodChannel('plugins.flutter.io/camera');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      camera,
      (call) async => call.method == 'availableCameras' ? <Object?>[] : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        camera,
        null,
      ),
    );
    await tester.pumpWidget(
      QuietakeApp(
        store: session.store,
        auth: FakeAuthenticator(),
        castBackend: session.cast.backend,
        session: session,
      ),
    );
    await tester.pump();
    // The camera screen checks for pending captures when it opens and holds
    // the vault key meanwhile; that file work needs real time to end.
    var idle = false;
    unawaited(session.vault.idle.then((_) => idle = true));
    for (var i = 0; i < 200 && !idle; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    return (session: session, capture: capture);
  }

  Future<void> lock(WidgetTester tester) async {
    await tester.tap(find.byKey(Keys.lockNow));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  Future<void> unlock(WidgetTester tester) async {
    await tester.tap(find.byKey(Keys.lockBiometric));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('locking drops the vault key and unlocking returns it', (
    tester,
  ) async {
    final app = await boot(tester);
    expect(app.session.vault.hasKey, isTrue);
    await lock(tester);
    expect(find.byKey(Keys.lockBiometric), findsOneWidget);
    expect(app.session.vault.hasKey, isFalse);
    await unlock(tester);
    expect(find.byKey(Keys.lockBiometric), findsNothing);
    expect(app.session.vault.hasKey, isTrue);
    late List<int> bytes;
    await tester.runAsync(
      () async => bytes = await app.session.vault.readAll(app.capture),
    );
    expect(bytes, [1, 2, 3]);
  });

  testWidgets('a lock in the background rebuilds the screens without waiting '
      'for a frame', (tester) async {
    await boot(tester);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    // No pump: a paused app gets no frames from the platform, and screens
    // only let go of decoded media when they are rebuilt.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    final camera = find.byType(CaptureScreen, skipOffstage: false);
    expect(tester.widget<CaptureScreen>(camera).active, isFalse);
  });

  testWidgets('the key is dropped although the receiver never answers', (
    tester,
  ) async {
    final app = await boot(tester, backend: _SilentCast());
    await lock(tester);
    expect(find.byKey(Keys.lockBiometric), findsOneWidget);
    expect(app.session.vault.hasKey, isFalse);
  });

  testWidgets('a lock while the vault is still opening drops the key', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final key = sodium.crypto.secretBox.keygen();
    addTearDown(key.dispose);
    late Directory dir;
    await tester.runAsync(
      () async =>
          dir = await Directory.systemTemp.createTemp('quietake-lock-start'),
    );
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    const camera = MethodChannel('plugins.flutter.io/camera');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(paths, (_) async => dir.path);
    messenger.setMockMethodCallHandler(
      camera,
      (call) async => call.method == 'availableCameras' ? <Object?>[] : null,
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      messenger.setMockMethodCallHandler(paths, null);
      messenger.setMockMethodCallHandler(camera, null);
      await tester.runAsync(() => dir.delete(recursive: true));
    });
    await tester.pumpWidget(
      QuietakeApp(
        store: _CachedStore(sodium, key),
        auth: FakeAuthenticator(isAvailable: false),
        castBackend: FakeCastBackend(),
      ),
    );
    await tester.pump();
    tester.widget<LockScreen>(find.byType(LockScreen)).onUnlocked(key.copy());
    // The owner leaves while the vault is still opening.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    final screen = find.byType(CaptureScreen, skipOffstage: false);
    bool held() =>
        screen.evaluate().isEmpty ||
        tester.widget<CaptureScreen>(screen).session.vault.hasKey;
    for (var i = 0; i < 150 && held(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      // A paused app schedules no frames; the test needs one to see the
      // session through the widget tree.
      tester.binding.scheduleForcedFrame();
      await tester.pump();
    }
    expect(screen, findsOneWidget);
    expect(tester.widget<CaptureScreen>(screen).active, isFalse);
    expect(held(), isFalse);
  });

  test('a running save keeps the key until it ends', () async {
    final key = sodium.crypto.secretBox.keygen();
    final dir = await Directory.systemTemp.createTemp('quietake-lock-key');
    final vault = Vault(VaultCrypto(sodium), key, dir);
    final session = Session(
      vault: vault,
      server: await MediaServer.start(vault),
      cast: CastController(vault, FakeCastBackend()),
      store: MasterKeyStore(sodium, dir),
    );
    addTearDown(() async {
      await session.close();
      await dir.delete(recursive: true);
    });
    final save = Completer<void>();
    final running = vault.whileBusy(() => save.future);
    final dropped = session.dropKeyWhenIdle(() => true);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(vault.hasKey, isTrue);
    save.complete();
    await running;
    await dropped;
    expect(vault.hasKey, isFalse);
  });

  testWidgets('an unlock during a running save keeps the key afterwards', (
    tester,
  ) async {
    final app = await boot(tester);
    final save = Completer<void>();
    final running = app.session.vault.whileBusy(() => save.future);
    await lock(tester);
    await unlock(tester);
    expect(find.byKey(Keys.lockBiometric), findsNothing);
    save.complete();
    await running;
    await tester.pump();
    expect(app.session.vault.hasKey, isTrue);
  });

  testWidgets('a key of another vault does not unlock', (tester) async {
    final other = sodium.crypto.secretBox.keygen();
    addTearDown(other.dispose);
    final app = await boot(tester, storeKey: other);
    await lock(tester);
    expect(app.session.vault.hasKey, isFalse);
    await unlock(tester);
    expect(find.byKey(Keys.lockBiometric), findsOneWidget);
    expect(app.session.vault.hasKey, isFalse);
  });
}
