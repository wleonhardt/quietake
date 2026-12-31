import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quietake/camera/burst_setting.dart';
import 'package:quietake/camera/capture_screen.dart';
import 'package:quietake/cast/cast_controller.dart';
import 'package:quietake/crypto/vault_crypto.dart';
import 'package:quietake/gallery/gallery_screen.dart';
import 'package:quietake/keys.dart';
import 'package:quietake/library/private_catalog.dart';
import 'package:quietake/media/media_server.dart';
import 'package:quietake/session.dart';
import 'package:quietake/vault/master_key_store.dart';
import 'package:quietake/vault/vault.dart';
import 'package:sodium/sodium_sumo.dart';

import '../test_support/controlled_camera.dart';
import '../test_support/fake_cast_backend.dart';

/// A camera whose orientation lock works.
class _CastCamera extends ControlledCamera {
  _CastCamera(super.directory) {
    empty = false;
  }
  final focus = <Point<double>?>[];
  final exposure = <Point<double>?>[];
  bool refuse = false;

  @override
  Future<void> setFocusPoint(int cameraId, Point<double>? point) async {
    focus.add(point);
    if (refuse) throw CameraException('focus', 'unsupported');
  }

  @override
  Future<void> setExposurePoint(int cameraId, Point<double>? point) async {
    exposure.add(point);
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
  _CastCamera camera,
  Session session,
  FakeCastBackend backend,
  Future<void> Function(bool Function()) until,
});

/// Opens the capture screen on [makeCamera] with a cast session available.
Future<_Booted> _boot(
  WidgetTester tester,
  ControlledCamera Function(Directory) makeCamera,
) async {
  FlutterSecureStorage.setMockInitialValues({'camera.burstSize': '3'});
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
    () => tester.pumpWidget(MaterialApp(home: CaptureScreen(session: session))),
  );
  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 150 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(done(), isTrue);
  }

  await until(() => find.byKey(Keys.preview).evaluate().isNotEmpty);
  return (
    camera: camera as _CastCamera,
    session: session,
    backend: backend,
    until: until,
  );
}

void main() {
  testWidgets('a saved burst size of three takes three photos', (tester) async {
    final booted = await _boot(tester, _CastCamera.new);
    await tester.longPress(find.byKey(Keys.shutter));
    await booted.until(
      () => find.text('Saved 3 photos securely').evaluate().isNotEmpty,
    );
    await tester.runAsync(() async {
      expect((await booted.session.vault.list()).length, 3);
    });
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('a burst size changed in Settings applies on return', (
    tester,
  ) async {
    final booted = await _boot(tester, _CastCamera.new);
    // Its first load must start outside the fake clock, or teardown hangs.
    await tester.runAsync(() async {
      await tester.tap(find.byKey(Keys.openGallery));
      await tester.pump();
      await tester.pump();
    });
    await booted.until(() => find.byType(GalleryScreen).evaluate().isNotEmpty);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() => BurstSetting.save(5));
    await tester.runAsync(
      () async => tester.state<NavigatorState>(find.byType(Navigator)).pop(),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await booted.until(() => find.byType(GalleryScreen).evaluate().isEmpty);
    await tester.longPress(find.byKey(Keys.shutter));
    await booted.until(
      () => find.textContaining('photos securely').evaluate().isNotEmpty,
    );
    expect(find.text('Saved 5 photos securely'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('a burst still says when its tags were not applied', (
    tester,
  ) async {
    final booted = await _boot(tester, _CastCamera.new);
    final catalog = booted.session.vault.catalog;
    final id = (await tester.runAsync(() => catalog.createAlbum('Trip')))!;
    await tester.runAsync(() => tester.tap(find.byKey(Keys.captureAlbum)));
    await booted.until(
      () => find.byKey(Keys.captureAlbumChoose(id)).evaluate().isNotEmpty,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(Keys.captureAlbumChoose(id)));
    await tester.pump();
    await tester.tap(find.byKey(Keys.tagPickerApply));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await booted.until(
      () => find.byKey(Keys.tagPickerApply).evaluate().isEmpty,
    );
    // A folder in the catalog's place makes every tag write fail.
    await tester.runAsync(() async {
      final path =
          '${booted.session.vault.dir.path}/${PrivateCatalog.fileName}';
      await File(path).delete();
      await File('$path/blocked').create(recursive: true);
    });
    await tester.pump(); // The picker's result arrived in runAsync above.
    await tester.longPress(find.byKey(Keys.shutter));
    await booted.until(
      () => find.textContaining('Saved 3 photos').evaluate().isNotEmpty,
    );
    expect(find.textContaining('Tags were not applied'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    // The burst's tag writes belong to the fake clock, so teardown, which runs
    // outside it, would wait for them forever.
    await tester.pumpWidget(const SizedBox());
    unawaited(catalog.close());
    await tester.pump();
  });
}
