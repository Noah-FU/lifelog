import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show FontLoader;

/// Loads the real Roboto + MaterialIcons fonts for golden tests so screenshots
/// do not depend on flutter_test's placeholder "Ahem" font.
///
/// The Flutter SDK is discovered via FLUTTER_ROOT or by walking up from the
/// running Dart executable; no machine-specific paths are hardcoded. If the
/// fonts are unavailable, loading is skipped instead of failing the suite.
Future<void> loadTestFonts() async {
  final dir = _materialFontsDir();
  if (dir == null) return;

  const files = <String>[
    'roboto-regular.ttf',
    'roboto-bold.ttf',
    'materialicons-regular.otf',
  ];
  if (files.any((name) => !File('${dir.path}/$name').existsSync())) return;

  Future<ByteData> bytes(String name) async =>
      ByteData.sublistView(Uint8List.fromList(File('${dir.path}/$name').readAsBytesSync()));

  final text = FontLoader('Roboto')
    ..addFont(bytes('roboto-regular.ttf'))
    ..addFont(bytes('roboto-bold.ttf'));
  await text.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(bytes('materialicons-regular.otf'));
  await icons.load();
}

Directory? _materialFontsDir() {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null && root.isNotEmpty) {
    final fromEnv = Directory('$root/bin/cache/artifacts/material_fonts');
    if (fromEnv.existsSync()) return fromEnv;
  }

  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    final candidate = Directory('${dir.path}/bin/cache/artifacts/material_fonts');
    if (candidate.existsSync()) return candidate;
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  return null;
}
