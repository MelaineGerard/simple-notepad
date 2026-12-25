## 0.3.1 — 2026-12-25

### Fixed
- The document no longer jumps to the middle of the editor when it loses focus, for example when a dialog opens (#67).
- The application no longer crashes at random while closing (#70).

### Internal
- Reorganized the code into a hexagonal architecture: a pure Dart domain, use cases behind ports, plugin adapters and the Flutter interface. Saved settings and sessions keep their format. See the README (#69).
- Flutter application version `0.3.1+3`; About and Snap version `0.3.1`.

### Dependency updates (#67)
- `file_picker`: 13.3.0 → 13.6.3. “Save as” uses `pickDirectory()`, which replaces the deprecated `getDirectoryPath()`.
- `yaru`: 11.0.0 → 12.0.0 and `printing`: 5.15.1 → 6.0.0. Both moved to the standalone `material_ui` package, so the app now imports it instead of the deprecated `package:flutter/material.dart`.
- `pdf`: 3.13.1 → 3.14.0.
- `window_manager`: 0.5.1 → 0.5.2. Later releases are blocked by `yaru`, whose `yaru_window_manager` 0.1.3 requires `^0.5.1`.
- Removed the `archive 4.4.0` override; the image dependency now resolves a compatible version by itself.
- Building requires Flutter 3.50+ / Dart 3.14+.

**Full changelog:** https://github.com/MelaineGerard/simple-notepad/compare/0.3.0...0.3.1
