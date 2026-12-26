import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quietake/library/private_catalog.dart';
import 'package:quietake/limits.dart';
import 'package:quietake/sync/sync_service.dart';

void main() {
  test('a vault that fits the catalog also fits a restore', () {
    // About 190 bytes of catalog per synced capture (name, random server
    // name and a little metadata).
    expect(maxBackupCaptures * 190, lessThanOrEqualTo(maxCatalogBytes));
    expect(PrivateCatalog.maxBytes, maxCatalogBytes);
    expect(SyncService.maxListingBytes, maxListingBytes);
  });

  test('the recovery tool accepts what the app can produce', () {
    final source = File('recover/source.go').readAsStringSync();
    final names = File('recover/names.go').readAsStringSync();
    expect(source, contains('captures > $maxBackupCaptures'));
    expect(
      source,
      contains(
        'const maxListingBytes = ${maxListingBytes ~/ (1024 * 1024)} * 1024 * 1024',
      ),
    );
    // The tool reads a catalog up to twice the app's limit.
    expect(
      names,
      contains(
        'const maxCatalogBytes = ${2 * maxCatalogBytes ~/ (1024 * 1024)} << 20',
      ),
    );
  });
  test('the Android background uploader accepts what the app can produce', () {
    // Decision 048. The uploader reads a library index up to twice the app's
    // limit, like the recovery tool.
    final transfer = File(
      'android/app/src/main/kotlin/cam/quietake/app/BackgroundTransfer.kt',
    ).readAsStringSync();
    expect(
      transfer,
      contains(
        'const val MAX_CATALOG_BYTES = ${2 * maxCatalogBytes ~/ (1024 * 1024)}L * 1024 * 1024',
      ),
    );
    expect(transfer, isNot(contains('4 * 1024 * 1024')));
    final uploads = File(
      'android/app/src/main/kotlin/cam/quietake/app/BackgroundUploads.kt',
    ).readAsStringSync();
    expect(
      uploads,
      contains('const val MAX_REMOTE_NAMES = $maxBackgroundNames'),
    );
    final connection = RegExp(
      r'const val MAX_CONNECTION_BYTES = (\d+) \* 1024 \* 1024',
    ).firstMatch(uploads);
    expect(connection, isNotNull);
    // A name pair is about 80 bytes of JSON; 200 leaves room for long names.
    expect(
      maxBackgroundNames * 200,
      lessThanOrEqualTo(int.parse(connection!.group(1)!) * 1024 * 1024),
    );
  });
}
