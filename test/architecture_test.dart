import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What each layer may import. Dependencies point towards the domain; only
/// main.dart, the composition root, is allowed to see everything.
const _allowed = {
  'domain': [
    'dart:async', 'dart:convert', 'dart:typed_data',
    'package:characters/',
    'package:simple_notepad/domain/',
  ],
  'application': [
    'dart:async', 'dart:convert', 'dart:typed_data',
    'package:simple_notepad/domain/',
    'package:simple_notepad/application/',
  ],
  'infrastructure': [
    'dart:io', 'dart:typed_data',
    'package:file_picker/', 'package:pdf/', 'package:printing/',
    'package:shared_preferences/', 'package:window_manager/',
    'package:simple_notepad/domain/',
    'package:simple_notepad/application/ports/',
    'package:simple_notepad/infrastructure/',
  ],
  'presentation': [
    'dart:math',
    'package:flutter/', 'package:material_ui/', 'package:yaru/',
    'package:simple_notepad/domain/',
    'package:simple_notepad/application/',
    'package:simple_notepad/presentation/',
  ],
};

void main() {
  final directive = RegExp(r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''', multiLine: true);

  test('every source file belongs to a known layer', () {
    final roots = Directory('lib').listSync(recursive: true).whereType<File>()
        .map((file) => file.uri.pathSegments[1]).toSet();
    expect(roots, unorderedEquals([..._allowed.keys, 'main.dart']));
  });

  for (final MapEntry(key: layer, value: allowed) in _allowed.entries) {
    test('$layer only depends on what it is allowed to', () {
      final files = Directory('lib/$layer').listSync(recursive: true)
          .whereType<File>().where((file) => file.path.endsWith('.dart')).toList();
      expect(files, isNotEmpty);
      final violations = [
        for (final file in files)
          for (final match in directive.allMatches(file.readAsStringSync()))
            if (!allowed.any(match[1]!.startsWith)) '${file.path} -> ${match[1]}',
      ];
      expect(violations, isEmpty);
    });
  }
}
