import 'dart:io';
import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quietake/cast/cast_controller.dart';
import 'package:quietake/crypto/vault_crypto.dart';
import 'package:quietake/keys.dart';
import 'package:quietake/lock/recovery_screen.dart';
import 'package:quietake/lock/lock_screen.dart';
import 'package:quietake/main.dart';
import 'package:quietake/media/media_server.dart';
import 'package:quietake/privacy/screen_privacy.dart';
import 'package:quietake/session.dart';
import 'package:quietake/vault/master_key_store.dart';
import 'package:quietake/vault/vault.dart';
import 'package:sodium/sodium_sumo.dart';

import 'package:quietake/vault/recovery_words.dart';

import '../test_support/fake_authenticator.dart';
import '../test_support/fake_cast_backend.dart';

class _DelayedDisconnectBackend extends FakeCastBackend {
  Future<void>? disconnectGate;

  @override
  Future<void> disconnect() async {
    await disconnectGate;
    await super.disconnect();
  }
}

void main() {
  for (final backgroundBeforeReady in [false, true]) {
    testWidgets(
      'background lock hides pushed routes and restores route after unlock; queued=$backgroundBeforeReady',
      (tester) async {
        bool? frameworkHandlesBack;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
              frameworkHandlesBack = call.arguments as bool;
            }
            return null;
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          );
        });
        late Directory dir;
        late Session session;
        // The vault frees its key behind the lock (R90), so the unlocks below
        // use a copy taken before any lock.
        late SecureKey unlockKey;
        final backend = _DelayedDisconnectBackend();
        final auth = FakeAuthenticator(isAvailable: false, answer: false);
        await tester.runAsync(() async {
          final sodium = await SodiumSumoInit.init();
          dir = await Directory.systemTemp.createTemp('quietake-lock');
          await File('${dir.path}/vault.keyfile.json').writeAsString('{}');
          final store = MasterKeyStore(sodium, dir);
          final vault = Vault(
            VaultCrypto(sodium),
            sodium.crypto.secretBox.keygen(),
            Directory('${dir.path}/vault')..createSync(),
          );
          session = Session(
            vault: vault,
            server: await MediaServer.start(vault),
            cast: CastController(vault, backend),
            store: store,
          );
          unlockKey = vault.masterKeyForTests.copy();
        });
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox());
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pump();
          await tester.runAsync(() async {
            await session.server.close();
            session.cast.dispose();
            unlockKey.dispose();
            session.vault.dispose();
            await dir.delete(recursive: true);
          });
          await tester.pump();
        });
        final camerasReady = Completer<List<Object?>>();
        var cameraQueries = 0;
        addTearDown(() {
          if (!camerasReady.isCompleted) camerasReady.complete([]);
        });
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/camera'),
          (call) async {
            if (call.method != 'availableCameras') return null;
            cameraQueries++;
            return camerasReady.future;
          },
        );
        await tester.pumpWidget(
          QuietakeApp(
            store: session.store,
            auth: auth,
            castBackend: session.cast.backend,
            session: session,
          ),
        );
        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.title, 'Quietake');
        expect(app.themeMode, ThemeMode.system);
        expect(app.theme!.brightness, Brightness.light);
        expect(app.darkTheme!.brightness, Brightness.dark);
        expect(app.highContrastTheme, isNotNull);
        expect(app.highContrastDarkTheme, isNotNull);
        final readyBy = DateTime.now().add(const Duration(seconds: 5));
        while (find.byKey(Keys.openGallery).evaluate().isEmpty ||
            cameraQueries == 0) {
          if (DateTime.now().isAfter(readyBy)) {
            fail('Authenticated camera recovery did not finish');
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump();
        }
        expect(
          tester.widget<IconButton>(find.byKey(Keys.openGallery)).onPressed,
          isNotNull,
          reason: 'An initial gallery tap must queue until recovery is ready',
        );
        final semantics = tester.ensureSemantics();
        expect(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
        await tester.tap(find.byKey(Keys.openGallery));
        await tester.tap(find.byKey(Keys.openGallery));
        await tester.pump();
        expect(find.byKey(Keys.gallerySettings), findsNothing);
        if (backgroundBeforeReady) {
          for (final state in [
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.paused,
            AppLifecycleState.hidden,
            AppLifecycleState.inactive,
            AppLifecycleState.resumed,
          ]) {
            tester.binding.handleAppLifecycleStateChanged(state);
          }
          await tester.pump();
          expect(find.byKey(Keys.lockUnlock).hitTestable(), findsOneWidget);
          tester
              .widget<LockScreen>(find.byType(LockScreen))
              .onUnlocked(unlockKey.copy());
          await tester.pump();
        }
        camerasReady.complete([]);
        if (backgroundBeforeReady) {
          final unlockedBy = DateTime.now().add(const Duration(seconds: 5));
          while (tester
                  .widget<IconButton>(find.byKey(Keys.openGallery))
                  .onPressed ==
              null) {
            if (DateTime.now().isAfter(unlockedBy)) {
              fail('Camera reopen deadline');
            }
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 10)),
            );
            await tester.pump();
          }
          expect(
            find.byKey(Keys.gallerySettings),
            findsNothing,
            reason: 'A queued pre-lock tap cannot navigate after unlock',
          );
          await tester.tap(find.byKey(Keys.openGallery));
        }
        final galleryBy = DateTime.now().add(const Duration(seconds: 5));
        while (find.byKey(Keys.gallerySettings).evaluate().isEmpty) {
          if (DateTime.now().isAfter(galleryBy)) {
            fail('Queued gallery navigation deadline');
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump();
        }
        await tester.pump(const Duration(milliseconds: 500));
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        for (final brightness in Brightness.values) {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            Theme.of(tester.element(find.byKey(Keys.gallerySettings)))
                .brightness,
            brightness,
          );
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(
          find.byKey(Keys.gallerySettings).hitTestable(),
          findsNothing,
          reason: 'Rapid taps must not push duplicate gallery routes',
        );
        expect(frameworkHandlesBack, isFalse);
        await tester.tap(find.byKey(Keys.openGallery));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byKey(Keys.gallerySettings).hitTestable(), findsNothing);
        expect(find.byKey(Keys.lockUnlock).hitTestable(), findsOneWidget);
        expect(frameworkHandlesBack, isTrue);
        await tester.tap(find.byKey(Keys.lockRecovery));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byKey(Keys.lockUnlock).hitTestable(), findsOneWidget);
        expect(find.byKey(Keys.gallerySettings).hitTestable(), findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byKey(Keys.lockUnlock).hitTestable(), findsOneWidget);
        tester
            .widget<LockScreen>(find.byType(LockScreen))
            .onUnlocked(unlockKey.copy());
        await tester.pump();
        expect(find.byKey(Keys.gallerySettings).hitTestable(), findsOneWidget);
        expect(
          frameworkHandlesBack,
          isTrue,
          reason: 'Android must dispatch Back to the restored gallery route',
        );
        // Transient focus loss alone must not lock the vault.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        expect(find.byKey(Keys.gallerySettings).hitTestable(), findsOneWidget);
        // A deliberate native departure must lock without waiting for paused.
        final disconnected = Completer<void>();
        backend.disconnectGate = disconnected.future;
        backend.loadedUrl = Uri.parse('http://127.0.0.1/synthetic');
        addTearDown(() {
          if (!disconnected.isCompleted) disconnected.complete();
        });
        var departureComplete = false;
        ui.channelBuffers.push(
          ScreenPrivacy.channel.name,
          const StandardMethodCodec().encodeMethodCall(
            const MethodCall('userLeaving'),
          ),
          (_) => departureComplete = true,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byKey(Keys.gallerySettings).hitTestable(), findsNothing);
        expect(find.byKey(Keys.lockUnlock).hitTestable(), findsOneWidget);
        expect(
          departureComplete,
          isFalse,
          reason: 'Native completion must wait for receiver teardown',
        );
        expect(backend.loadedUrl, isNotNull);
        disconnected.complete();
        await tester.pump();
        expect(departureComplete, isTrue);
        expect(backend.loadedUrl, isNull);
        tester
            .widget<LockScreen>(find.byType(LockScreen))
            .onUnlocked(unlockKey.copy());
        await tester.pump();
        expect(find.byKey(Keys.gallerySettings).hitTestable(), findsOneWidget);
        expect(frameworkHandlesBack, isTrue);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byKey(Keys.gallerySettings).hitTestable(), findsNothing);
        expect(frameworkHandlesBack, isFalse);
      },
    );
  }
  testWidgets('an unlock from a superseded lock gate is rejected', (
    tester,
  ) async {
    late Directory dir;
    late Session session;
    await tester.runAsync(() async {
      final sodium = await SodiumSumoInit.init();
      dir = await Directory.systemTemp.createTemp('quietake-epoch');
      await File('${dir.path}/vault.keyfile.json').writeAsString('{}');
      final vault = Vault(
        VaultCrypto(sodium),
        sodium.crypto.secretBox.keygen(),
        Directory('${dir.path}/vault')..createSync(),
      );
      session = Session(
        vault: vault,
        server: await MediaServer.start(vault),
        cast: CastController(vault, FakeCastBackend()),
        store: MasterKeyStore(sodium, dir),
      );
    });
    const camera = MethodChannel('plugins.flutter.io/camera');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      camera,
      (call) async => call.method == 'availableCameras' ? <Object?>[] : null,
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      ScreenPrivacy.channel,
      (call) async => call.method == 'status' ? {'captured': false} : null,
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        camera,
        null,
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        ScreenPrivacy.channel,
        null,
      );
    });
    void capture(bool captured, int generation) {
      ui.channelBuffers.push(
        ScreenPrivacy.channel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('state', {
            'captured': captured,
            'backgrounded': false,
            'generation': generation,
          }),
        ),
        (_) {},
      );
    }

    await tester.pumpWidget(
      QuietakeApp(
        store: session.store,
        auth: FakeAuthenticator(isAvailable: false),
        castBackend: session.cast.backend,
        session: session,
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
    }

    await settle();
    // The vault drops its key behind the lock, so keep a copy to unlock with.
    final key = session.vault.masterKeyForTests.copy();
    addTearDown(key.dispose);
    // Background lock opens gate A.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle();
    final stale = tester.widget<LockScreen>(find.byType(LockScreen)).onUnlocked;
    // A screen-capture lock while locked opens gate B and retires A.
    capture(true, 1);
    await tester.pump();
    capture(false, 2);
    await tester.pump();
    stale(key.copy());
    await tester.pump();
    expect(find.byKey(Keys.lockUnlock).hitTestable(), findsOneWidget);
    tester
        .widget<LockScreen>(find.byType(LockScreen))
        .onUnlocked(key.copy());
    await tester.pump();
    expect(find.byKey(Keys.lockUnlock).hitTestable(), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      // Like the test above: the shell's unlock queued a sync whose fake-async
      // work never settles, so close the owned resources directly.
      await session.server.close();
      session.cast.dispose();
      session.vault.dispose();
      await dir.delete(recursive: true);
    });
  });

  for (final size in [const Size(800, 360), const Size(360, 640)]) {
    testWidgets('recovery fits $size at large text scale', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => MediaQuery(
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: RecoveryScreen(
            recoveryWords: List.filled(21, 'celebrate').join(' '),
            recoveryKey: List.filled(11, 'TEST').join(' '),
            fingerprint: 'abcd ef01',
            onDone: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(Keys.recoveryDone),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.byKey(Keys.recoveryDone).hitTestable(), findsOneWidget);
    });
  }
  testWidgets('recovery shows the words first and the text on request', (
    tester,
  ) async {
    final words = List.generate(21, (i) => 'word$i').join(' ');
    await tester.pumpWidget(
      MaterialApp(
        home: RecoveryScreen(
          recoveryWords: words,
          recoveryKey: 'SYNTHETIC TEXT FORM',
          fingerprint: 'abcd ef01',
          onDone: () {},
        ),
      ),
    );
    String shown() =>
        tester.widget<SelectableText>(find.byKey(Keys.recoveryKeyText)).data!;
    expect(shown(), startsWith('1\u00a0word0   2\u00a0word1   '));
    expect(RecoveryWords.wordsOf(shown()).join(' '), words);
    expect(find.text('Show as text'), findsOneWidget);
    await tester.ensureVisible(find.byKey(Keys.recoveryShowText));
    await tester.tap(find.byKey(Keys.recoveryShowText));
    await tester.pump();
    expect(shown(), 'SYNTHETIC TEXT FORM');
    expect(find.text('Show as words'), findsOneWidget);
    // Without the confirm step (Settings), Done is final.
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: RecoveryScreen(
          key: UniqueKey(),
          recoveryWords: words,
          recoveryKey: 'SYNTHETIC TEXT FORM',
          fingerprint: 'abcd ef01',
          onDone: () => done++,
        ),
      ),
    );
    await tester.ensureVisible(find.byKey(Keys.recoveryDone));
    await tester.tap(find.byKey(Keys.recoveryDone));
    expect(done, 1);
  });

  testWidgets('setup asks for one word of the saved key before Done counts', (
    tester,
  ) async {
    final words = List.generate(21, (i) => 'word$i');
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: RecoveryScreen(
          confirm: true,
          recoveryWords: words.join(' '),
          recoveryKey: 'AAAA BBBB CCCC',
          fingerprint: 'abcd ef01',
          onDone: () => done++,
        ),
      ),
    );
    Future<int> askBack() async {
      await tester.ensureVisible(find.byKey(Keys.recoveryDone));
      await tester.tap(find.byKey(Keys.recoveryDone));
      await tester.pump();
      expect(find.byKey(Keys.recoveryKeyText), findsNothing);
      final label = tester
          .widget<TextField>(find.byKey(Keys.recoveryConfirmField))
          .decoration!
          .labelText!;
      return int.parse(label.split(' ').last);
    }

    Future<void> answer(String text) async {
      await tester.enterText(find.byKey(Keys.recoveryConfirmField), text);
      await tester.tap(find.byKey(Keys.recoveryConfirmOk));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    var asked = await askBack();
    expect(done, 0);
    expect(find.textContaining('Type word $asked'), findsOneWidget);
    await answer(words[asked % 21]);
    expect(done, 0);
    expect(
      find.text('That is not word $asked. Check your saved copy.'),
      findsOneWidget,
    );
    // Going back shows the key again; the next try asks anew.
    await tester.tap(find.byKey(Keys.recoveryConfirmBack));
    await tester.pump();
    expect(find.byKey(Keys.recoveryKeyText), findsOneWidget);
    asked = await askBack();
    expect(find.byKey(Keys.recoveryConfirmError), findsNothing);
    await answer(' ${words[asked - 1].toUpperCase()} ');
    expect(done, 1);
    // The whole key is accepted too, as numbered words or as text.
    await answer([for (final (i, w) in words.indexed) '${i + 1} $w'].join(' '));
    expect(done, 2);
    await answer('AAAA-BBBB CCCC');
    expect(done, 3);
    await answer('AAAA BBBB');
    expect(done, 3);
  });

  testWidgets('recovery explains retained files and optional NAS passphrase', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RecoveryScreen(
          recoveryWords: 'synthetic test words',
          recoveryKey: 'SYNTHETIC TEST VALUE',
          fingerprint: 'abcd ef01',
          onDone: () {},
        ),
      ),
    );
    expect(find.textContaining('encrypted files'), findsOneWidget);
    expect(find.textContaining('enabled'), findsOneWidget);
    // "Fingerprint" is the finger on the sensor; the key has a check code.
    expect(find.text('Check code abcd ef01'), findsOneWidget);
    expect(find.textContaining('ingerprint'), findsNothing);
    expect(find.textContaining('There is no other way'), findsNothing);
    expect(find.textContaining('key alone'), findsNothing);
  });
}
