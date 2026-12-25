import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/application/settings_service.dart';
import 'package:simple_notepad/presentation/observable_listenable.dart';
import 'package:yaru/yaru.dart';

class SimpleNotepadApplication extends StatelessWidget {
  final SettingsService settings;
  final Widget home;

  const SimpleNotepadApplication({super.key, required this.settings, required this.home});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ObservableListenable(settings),
      builder: (context, _) => YaruTheme(builder: (context, yaru, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: yaru.theme,
          darkTheme: yaru.darkTheme,
          themeMode: settings.current.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: home,
        );
      }),
    );
  }
}
