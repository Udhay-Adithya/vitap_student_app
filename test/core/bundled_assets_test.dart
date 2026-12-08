import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The entries under `flutter: assets:` in pubspec.yaml.
List<String> _declaredAssets(String pubspec) {
  final assets = <String>[];
  var inAssets = false;
  for (final line in pubspec.split('\n')) {
    if (line == '  assets:') {
      inAssets = true;
      continue;
    }
    if (!inAssets) continue;
    final entry = RegExp(r'^    - (.+)$').firstMatch(line);
    if (entry == null) break;
    assets.add(entry.group(1)!.trim());
  }
  return assets;
}

void main() {
  // `.env` used to be declared as an asset, so the file shipped verbatim
  // inside every AAB and IPA, along with any line added to it for local
  // tooling. Keys now come in through --dart-define-from-file, and no dotfile
  // belongs in the bundle.
  test('no dotfile is declared as an asset', () {
    final assets = _declaredAssets(File('pubspec.yaml').readAsStringSync());

    expect(assets, isNotEmpty, reason: 'the asset list was not found');
    expect(
      assets.where((path) => path.split('/').last.startsWith('.')),
      isEmpty,
    );
  });
}
