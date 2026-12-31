import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quietake/camera/burst_setting.dart';
import 'package:quietake/camera/video_setting.dart';
import 'package:quietake/cast/cast_controller.dart';
import 'package:quietake/crypto/vault_crypto.dart';
import 'package:quietake/keys.dart';
import 'package:quietake/media/media_server.dart';
import 'package:quietake/session.dart';
import 'package:quietake/settings/settings_screen.dart';
import 'package:quietake/sync/sync_settings.dart';
import 'package:quietake/vault/master_key_store.dart';
import 'package:quietake/vault/trash_setting.dart';
import 'package:quietake/vault/vault.dart';
import 'package:sodium/sodium_sumo.dart';

import '../test_support/fake_cast_backend.dart';

void main() {
  late Directory dir;
  late Session session;

  Future<void> open(WidgetTester tester, {bool trashOne = false}) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    FlutterSecureStorage.setMockInitialValues({});
    await tester.runAsync(() async {
      final sodium = await SodiumSumoInit.init();
      dir = await Directory.systemTemp.createTemp('quietake-keep-deleted');
      final vault = Vault(
        VaultCrypto(sodium),
        sodium.crypto.secretBox.keygen(),
        dir,
      );
      final plain = await File('${dir.path}/input').writeAsBytes([1, 2, 3]);
      final file = await vault.ingestAs(plain, '2026-11-03T10-00-00.000Z.jpg');
      if (trashOne) await vault.trash(file);
      session = Session(
        vault: vault,
        server: await MediaServer.start(vault),
        cast: CastController(vault, FakeCastBackend()),
        store: MasterKeyStore(sodium, dir),
      );
    });
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        await session.close();
        await dir.delete(recursive: true);
      });
    });
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          initial: const SyncSettings(url: '', username: '', password: ''),
          session: session,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('keeping deleted captures is on until the owner turns it off', (
    tester,
  ) async {
    await open(tester);
    await tester.ensureVisible(find.byKey(Keys.settingsKeepDeleted));
    expect(
      tester.widget<SwitchListTile>(find.byKey(Keys.settingsKeepDeleted)).value,
      isTrue,
    );
    expect(await tester.runAsync(TrashSetting.load), isTrue);

    await tester.tap(find.byKey(Keys.settingsKeepDeleted));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byKey(Keys.settingsKeepDeleted)).value,
      isFalse,
    );
    expect(await tester.runAsync(TrashSetting.load), isFalse);
  });

  testWidgets('Storage counts captures in Recently deleted', (tester) async {
    await open(tester, trashOne: true);
    await tester.ensureVisible(find.byKey(Keys.settingsStorage));
    for (var i = 0; i < 100; i++) {
      final shown = tester.widget<Text>(find.byKey(Keys.settingsStorage)).data;
      if (shown != null && !shown.startsWith('Counting')) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    final text = tester.widget<Text>(find.byKey(Keys.settingsStorage)).data!;
    expect(text, contains('1 in Recently deleted'));
    expect(text, contains('30 days'));
  });

  testWidgets('the burst size choice is saved', (tester) async {
    await open(tester);
    await tester.ensureVisible(find.byKey(Keys.settingsBurstSize));
    await tester.tap(find.byKey(Keys.settingsBurstSize));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 photos').last);
    await tester.pumpAndSettle();
    expect(await tester.runAsync(BurstSetting.load), 10);
  });

  testWidgets('Settings opens Recently deleted', (tester) async {
    await open(tester, trashOne: true);
    await tester.ensureVisible(find.byKey(Keys.settingsRecentlyDeleted));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Keys.settingsRecentlyDeleted));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(Keys.recentlyDeletedScreen), findsOneWidget);
    for (var i = 0; i < 100; i++) {
      if (find.textContaining('days left').evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(find.textContaining('days left'), findsOneWidget);
  });

  testWidgets('Storage counts again after Recently deleted closes', (
    tester,
  ) async {
    await open(tester, trashOne: true);
    String stored() =>
        tester.widget<Text>(find.byKey(Keys.settingsStorage)).data!;
    Future<void> until(bool Function() done) async {
      for (var i = 0; i < 100 && !done(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(done(), isTrue);
    }

    await until(() => stored().contains('in Recently deleted'));
    await tester.ensureVisible(find.byKey(Keys.settingsRecentlyDeleted));
    await tester.tap(find.byKey(Keys.settingsRecentlyDeleted));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() async {
      for (final name in (await session.vault.trashedAt()).keys) {
        await session.vault.restore(File('${dir.path}/$name'));
      }
    });
    await tester.tap(find.byTooltip('Back').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await until(() => stored().startsWith('1 '));
    expect(stored(), isNot(contains('in Recently deleted')));
  });

  testWidgets('a setting that cannot be saved keeps its old value', (
    tester,
  ) async {
    await open(tester);
    FlutterSecureStoragePlatform.instance = _ReadOnlyStorage();
    await tester.ensureVisible(find.byKey(Keys.settingsKeepDeleted));
    await tester.tap(find.byKey(Keys.settingsKeepDeleted));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byKey(Keys.settingsKeepDeleted)).value,
      isTrue,
    );
    expect(find.text('Could not save. Retry.'), findsOneWidget);

    for (final (key, chosen, kept) in [
      (Keys.settingsBurstSize, '10 photos', '5 photos'),
      (Keys.settingsVideoQuality, VideoSetting.label(720), null),
    ]) {
      final shown = kept ?? VideoSetting.label(VideoSetting.standard);
      await tester.ensureVisible(find.byKey(key));
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
      await tester.tap(find.text(chosen).last);
      await tester.pumpAndSettle();
      expect(find.text(shown).hitTestable(), findsOneWidget);
      expect(find.text(chosen).hitTestable(), findsNothing);
    }
  });
}

class _ReadOnlyStorage extends FlutterSecureStoragePlatform {
  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) async => throw PlatformException(code: 'unavailable');
  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) async => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
