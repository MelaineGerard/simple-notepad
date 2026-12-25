# Simple Notepad

A clean, lightweight plain text editor for Linux — like Notepad, but for Linux.

[![Get it from the Snap Store](https://snapcraft.io/static/images/badges/en/snap-store-black.svg)](https://snapcraft.io/simple-notepad)

---

## Features

- Open, save, and save-as plain text files in independent tabs
- Unsaved-change indicators and Save / Discard / Cancel prompts for tab and window closing
- UTF-8, UTF-16 LE/BE, ISO-8859-1 and ASCII encodings; BOM detection on open
- Find and replace in the active tab, including match-case and replace-all
- Basic syntax highlighting for Python, JavaScript/TypeScript, JSON, YAML, Markdown and Dart (disable in Settings)
- Restore tabs, active document and cursor positions on startup, including recoverable unsaved drafts
- Optionally quit without being asked to save: unsaved drafts come back on the next start
- Tabs without a file are named after their first words
- Print the current document
- Dark mode toggle (persisted between sessions)
- Live word, character and line counts
- System or monospace editor font (persisted between sessions)
- Adjustable font size (12–32px, persisted between sessions)
- Distraction-free focus mode, with keyboard and mouse exit controls
- Undo/redo history with menu actions and keyboard shortcuts
- Minimal UI built with the Yaru (Ubuntu/GNOME) design system

Syntax coloring falls back to plain text above 200,000 UTF-16 code units to keep
large documents responsive. Disabling coloring skips tokenization entirely.

## Session recovery

Session recovery is enabled by default and can be disabled in Settings. It stores
local recovery data after edits and flushes the final session before quitting.
Existing files are reopened from disk; unsaved drafts are reapplied without
writing to those files. Missing files produce a warning, and their drafts become
unsaved tabs. Discarding a document explicitly removes its recovery draft.
Unrestorable recovery data is backed up separately before any replacement. If that
backup fails, recovery saving pauses and leaves the original data untouched.
Disabling recovery clears the stored session and its backups. Undo history is session-local and
starts fresh after restarting the app.

Turn off "Ask to save before quitting" in Settings to quit without a prompt and
find every unsaved draft on the next start. Nothing is written to your files.
Closing a tab still asks. Quitting also still asks when session recovery is
disabled or paused, because the drafts would be lost.

## Keyboard shortcuts

| Action | Shortcut |
|---|---|
| New document / tab | Ctrl+N or Ctrl+T |
| Open file | Ctrl+O |
| Close active tab | Ctrl+W |
| Quit with unsaved-change confirmation | Ctrl+Q |
| Save | Ctrl+S |
| Save as | Ctrl+Shift+S |
| Print | Ctrl+P |
| Find | Ctrl+F |
| Find and replace | Ctrl+H |
| Close search | Escape |
| Undo | Ctrl+Z |
| Redo | Ctrl+Y or Ctrl+Shift+Z |
| Toggle focus mode | F11 or Ctrl+Shift+F |
| Exit focus mode | Escape |

Focus mode hides the title/menu and status bars. The exit button remains available
for mouse users. Switching modes or changing font preferences keeps the text,
selection and undo history. Undo groups consecutive typing into native Flutter
history entries; editing after undo clears the redo branch.

Use **Open with encoding** for legacy files. The status bar selects the encoding
used for saving. Unsupported characters cause an error before any data is written.
Closing a tab or the window offers Save, Discard and Cancel; cancelling a file
picker or a failed write keeps the document open. Opening a file creates a tab;
reopening an already-open file selects its tab.

## Installation

### Snap Store

```bash
sudo snap install simple-notepad
```

### GitHub Releases

Pre-built binaries are available on the [Releases page](https://github.com/MelaineGerard/simple-notepad/releases) for both `x86_64` and `aarch64`:

| Format | Install |
|---|---|
| `.deb` | `sudo dpkg -i simple-notepad-<version>-amd64.deb` |
| `.rpm` | `sudo rpm -i simple-notepad-<version>-x86_64.rpm` |
| `AppImage` | `chmod +x simple-notepad-<version>-x86_64.AppImage && ./simple-notepad-<version>-x86_64.AppImage` |
| `.tar.gz` | Extract and run `bundle/simple_notepad` |

### Build from source

**Prerequisites**

- [Flutter SDK](https://docs.flutter.dev/get-started/install/linux) (stable channel, >=3.50.0)
- Linux build dependencies:

```bash
sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev
```

**Steps**

```bash
# Clone the repository
git clone https://github.com/melaine-gerard/simple-notepad.git
cd simple-notepad

# Install dependencies
flutter pub get

# Run in debug mode
flutter run -d linux

# Or build a release binary
flutter build linux --release
# Output: build/linux/x64/release/bundle/
```

## Tech stack

| | |
|---|---|
| Language | Dart 3.x |
| Framework | Flutter |
| UI theme | [Yaru](https://pub.dev/packages/yaru) |
| File picker | [file_picker](https://pub.dev/packages/file_picker) |
| Persistence | [shared_preferences](https://pub.dev/packages/shared_preferences) |
| PDF / Print | [pdf](https://pub.dev/packages/pdf) + [printing](https://pub.dev/packages/printing) |
| Packaging | Snapcraft, `.deb`, `.rpm`, AppImage |

## Architecture

The code follows a hexagonal (ports and adapters) architecture. Dependencies
point towards the domain:

| Directory | Contains | May depend on |
|---|---|---|
| `lib/domain` | Documents, encodings, search, syntax tokens, settings values | Pure Dart only |
| `lib/application` | Use cases (tabs, saving, quitting, session recovery, settings) and `ports/`, the interfaces they need | `domain` |
| `lib/infrastructure` | Adapters implementing the ports with plugins or `dart:io` | `domain`, `application/ports` |
| `lib/presentation` | Flutter/Yaru interface | `domain`, `application` |
| `lib/main.dart` | Composition root connecting ports to adapters | Everything |

To replace a technology, write a new adapter for its port and swap it in `main.dart`:

| Port | Current adapter |
|---|---|
| `DocumentStorage` | `LocalDocumentStorage` (`dart:io`) |
| `DocumentPicker` | `FilePickerDocumentPicker` (`file_picker`) |
| `DocumentPrinter` | `PdfDocumentPrinter` (`pdf` + `printing`) |
| `SessionRepository` | `SharedPreferencesSessionRepository` |
| `SettingsRepository` | `SharedPreferencesSettingsRepository` |
| `AppWindow` | `WindowManagerAppWindow` (`window_manager`) |
| `UserPrompts` | `DialogUserPrompts` (Flutter dialogs, in `presentation`) |

`test/architecture_test.dart` fails when a layer imports something it should not.

## Contributing

Pull requests are welcome. The project follows standard Flutter conventions — run `flutter analyze` and `flutter test` before submitting.

## License

See [LICENSE](LICENSE).
