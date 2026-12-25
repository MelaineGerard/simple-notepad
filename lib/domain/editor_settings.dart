enum EditorFont { system, monospace }

class EditorSettings {
  final bool darkMode;
  final double fontSize;
  final EditorFont editorFont;
  final bool syntaxHighlighting;
  final bool restoreSession;

  const EditorSettings({
    this.darkMode = false,
    this.fontSize = 14,
    this.editorFont = EditorFont.system,
    this.syntaxHighlighting = true,
    this.restoreSession = true,
  });

  EditorSettings copyWith({
    bool? darkMode,
    double? fontSize,
    EditorFont? editorFont,
    bool? syntaxHighlighting,
    bool? restoreSession,
  }) => EditorSettings(
        darkMode: darkMode ?? this.darkMode,
        fontSize: fontSize ?? this.fontSize,
        editorFont: editorFont ?? this.editorFont,
        syntaxHighlighting: syntaxHighlighting ?? this.syntaxHighlighting,
        restoreSession: restoreSession ?? this.restoreSession,
      );
}
