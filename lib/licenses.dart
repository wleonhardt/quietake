import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_version.dart';
import 'keys.dart';

bool _registered = false;

void showAppLicenses(BuildContext context) {
  if (!_registered) {
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(
        ['Quietake'],
        'Source code, build instructions and version history:\n'
        'https://github.com/wleonhardt/quietake\n\n'
        '${await rootBundle.loadString('LICENSE')}',
      );
      yield LicenseEntryWithLineBreaks([
        'EFF Long Wordlist',
      ], await rootBundle.loadString('assets/passphrases/LICENSE.txt'));
      if (defaultTargetPlatform == TargetPlatform.android) {
        final google = jsonDecode(
          await rootBundle.loadString(
            'assets/licenses/google-play-services-NOTICES.json',
          ),
        ) as Map<String, dynamic>;
        for (final notice in google['licenses'] as List) {
          yield LicenseEntryWithLineBreaks([
            'Google Play services / ${notice['package']} (Android)',
          ], notice['text'] as String);
        }
        yield LicenseEntryWithLineBreaks(
          ['kotlinx.coroutines (Android)'],
          await rootBundle.loadString(
            'assets/licenses/androidx-concurrent-futures-NOTICE.txt',
          ),
        );
      }
    });
    _registered = true;
  }
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => const LicensePage(
        key: Keys.licensesPage,
        applicationName: 'Quietake',
        applicationVersion: '$appVersion ($appBuild)',
      ),
    ),
  );
}
