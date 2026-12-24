import 'dart:io';

import '../test_support/test_vault.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quietake/cast/cast_controller.dart';
import 'package:quietake/main.dart';
import 'package:quietake/media/media_server.dart';
import 'package:quietake/session.dart';
import 'package:quietake/vault/master_key_store.dart';
import 'package:quietake/vault/vault.dart';

import '../test_support/fake_authenticator.dart';
import '../test_support/fake_cast_backend.dart';

/// An already-unlocked app for tests that are not about the lock screen:
/// the vault opens with the keystore key, no keyfile is written, so the
/// capture screen is the first thing on screen.
class TestApp {
  TestApp._(this.session, this.backend, this.auth);

  final Session session;
  final FakeCastBackend backend;
  final FakeAuthenticator auth;

  Vault get vault => session.vault;

  static Future<TestApp> unlocked() async {
    final vault = await openTestVault();
    final docs = await getApplicationDocumentsDirectory();
    final store = MasterKeyStore(vault.crypto.sodium, docs);
    if (await store.hasKeyfile) await store.keyfile.delete();
    final backend = FakeCastBackend();
    final session = Session(
      vault: vault,
      server: await MediaServer.start(vault),
      cast: CastController(vault, backend),
      store: store,
      randomRemoteNames: false,
    );
    return TestApp._(session, backend, FakeAuthenticator());
  }

  Widget widget({Duration? idleTimeout}) => QuietakeApp(
    idleTimeout: idleTimeout,
    store: session.store,
    auth: auth,
    castBackend: backend,
    session: session,
  );

  /// Gives the test vault a passcode without changing its key. Setup itself
  /// always creates a new key (decision 033), which could not open this vault.
  Future<void> setPasscode(String passcode) async {
    final key = (await session.store.cachedKey())!;
    try {
      await session.store.commitPasscode(key, passcode);
    } finally {
      key.dispose();
    }
  }

  Future<void> close() async {
    await session.close();
  }
}

/// Starting a cast turns the screen to landscape (`_onCast` in
/// `lib/camera/capture_screen.dart`), also while another screen is on top.
/// Measured on 2026-12-24: the turn ends up to a second after the cast is
/// reported started (emulator), so a tap or gesture aimed before it lands
/// where the target was in portrait. Wait for this before the next gesture.
bool screenIsLandscape(WidgetTester tester) =>
    tester.view.physicalSize.width > tester.view.physicalSize.height;

/// After a cast stops, Android turns back to the way the device is held
/// (about 0.8 s on the emulator); the iOS simulator stays as it is.
bool screenTurnedBack(WidgetTester tester) =>
    !Platform.isAndroid || !screenIsLandscape(tester);
