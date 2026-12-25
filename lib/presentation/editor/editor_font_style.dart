import 'package:simple_notepad/domain/editor_settings.dart';

extension EditorFontStyle on EditorFont {
  String get label => switch (this) {
    EditorFont.system => 'System (proportional)',
    EditorFont.monospace => 'Monospace',
  };

  String? get family => switch (this) {
    EditorFont.system => null,
    EditorFont.monospace => 'monospace',
  };

  List<String>? get familyFallback => switch (this) {
    EditorFont.system => null,
    EditorFont.monospace => const ['DejaVu Sans Mono', 'Liberation Mono', 'Noto Sans Mono'],
  };
}
