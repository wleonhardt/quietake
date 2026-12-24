import 'dart:io';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quietake/camera/capture_screen.dart';
import 'package:quietake/cast/cast_controller.dart';
import 'package:quietake/crypto/vault_crypto.dart';
import 'package:quietake/keys.dart';
import 'package:quietake/media/media_server.dart';
import 'package:quietake/session.dart';
import 'package:quietake/vault/master_key_store.dart';
import 'package:quietake/vault/vault.dart';
import 'package:sodium/sodium_sumo.dart';

import '../test_support/controlled_camera.dart';
import '../test_support/fake_cast_backend.dart';

/// A camera whose orientation lock works and whose photos are real.
class _CastCamera extends ControlledCamera {
  _CastCamera(super.directory) {
    empty = false;
  }

  @override
  Future<void> lockCaptureOrientation(
    int cameraId,
    DeviceOrientation orientation,
  ) async {}

  @override
  Future<void> unlockCaptureOrientation(int cameraId) async {}
}

typedef _Booted = ({
  Session session,
  FakeCastBackend backend,
  Future<void> Function(bool Function()) until,
});

/// Opens the capture screen on [makeCamera] with a cast session available.
Future<_Booted> _boot(
  WidgetTester tester,
  ControlledCamera Function(Directory) makeCamera, {
  bool reduceMotion = false,
}) async {
  FlutterSecureStorage.setMockInitialValues({});
  late Directory root;
  late Session session;
  late ControlledCamera camera;
  final backend = FakeCastBackend();
  final previous = CameraPlatform.instance;
  await tester.runAsync(() async {
    final sodium = await SodiumSumoInit.init();
    root = await Directory.systemTemp.createTemp('quietake-camera-cast-boot');
    final vault = Vault(
      VaultCrypto(sodium),
      sodium.crypto.secretBox.keygen(),
      root,
    );
    session = Session(
      vault: vault,
      server: await MediaServer.start(vault),
      cast: CastController(vault, backend),
      store: MasterKeyStore(sodium, root),
    );
    camera = makeCamera(root);
  });
  CameraPlatform.instance = camera;
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 100 && camera.disposed.length < camera.created; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    CameraPlatform.instance = previous;
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await session.close();
      await root.delete(recursive: true);
    });
  });
  await tester.runAsync(
    () => tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: MaterialApp(home: CaptureScreen(session: session)),
      ),
    ),
  );
  // The flash shows for 180 ms of wall-clock time, because the capture runs
  // outside the test clock. Looking every 20 ms for at most 150 looks missed
  // it on a loaded CI machine, so this looks every few milliseconds and stops
  // on a deadline instead of a count. A stall longer than the flash itself
  // can still miss it.
  Future<void> until(bool Function() done) async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (!done() && DateTime.now().isBefore(deadline)) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 2)),
      );
      await tester.pump();
    }
    expect(done(), isTrue);
  }

  await until(() => find.byKey(Keys.preview).evaluate().isNotEmpty);
  return (session: session, backend: backend, until: until);
}

void main() {
  testWidgets(
    'the capture flash has no fade with reduced motion and fades away otherwise',
    (tester) async {
      final booted = await _boot(tester, _CastCamera.new, reduceMotion: true);
      Duration? seen;
      // The preview can show before the camera has finished opening; a tap
      // on a disabled shutter takes no photo and the flash never comes.
      await booted.until(
        () =>
            tester.widget<IconButton>(find.byKey(Keys.shutter)).onPressed !=
            null,
      );
      await tester.runAsync(() => tester.tap(find.byKey(Keys.shutter)));
      await booted.until(() {
        final flash = find.byKey(Keys.captureFlash);
        if (flash.evaluate().isNotEmpty) {
          seen = tester.widget<AnimatedContainer>(flash).duration;
        }
        return seen != null;
      });
      expect(seen, Duration.zero);

      // Same screen with normal motion: the cue fades, then goes away.
      await tester.runAsync(
        () => tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(),
            child: MaterialApp(home: CaptureScreen(session: booted.session)),
          ),
        ),
      );
      await booted.until(
        () => find.byKey(Keys.captureFlash).evaluate().isEmpty,
      );
      seen = null;
      // The first photo may still be saving, which also disables the shutter.
      await booted.until(
        () =>
            tester.widget<IconButton>(find.byKey(Keys.shutter)).onPressed !=
            null,
      );
      await tester.runAsync(() => tester.tap(find.byKey(Keys.shutter)));
      await booted.until(() {
        final flash = find.byKey(Keys.captureFlash);
        if (flash.evaluate().isNotEmpty) {
          seen = tester.widget<AnimatedContainer>(flash).duration;
        }
        return seen != null;
      });
      expect(seen, greaterThan(Duration.zero));
      await booted.until(
        () => find.byKey(Keys.captureFlash).evaluate().isEmpty,
      );
    },
  );
}
