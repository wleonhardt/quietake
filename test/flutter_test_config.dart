import 'dart:async';

import 'package:quietake/vault/master_key_store.dart';

/// Runs around every host test file. Device tests keep the real cost, and
/// `master_key_store_test.dart` checks the real parameters.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  MasterKeyStore.cheapKeyfilesForTests = true;
  await testMain();
}
