import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Charge les vraies polices : celle des tests, bien plus large, fausserait
/// les contrôles de débordement.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const families = {
    'Figtree': ['Figtree-400', 'Figtree-500', 'Figtree-600', 'Figtree-700'],
    'ReemKufi': ['ReemKufi-600'],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
    }
    await loader.load();
  }
  await testMain();
}
