import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'screens/home_screen.dart';
import 'state/editor_controller.dart';
import 'state/settings_controller.dart';
import 'theme/froog_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: FroogTheme.surface,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: FroogTheme.surface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final settingsController = SettingsController();
  await settingsController.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsController),
        ChangeNotifierProvider(create: (_) => EditorController()),
      ],
      child: const FroogApp(),
    ),
  );
}

class FroogApp extends StatelessWidget {
  const FroogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Froog',
      debugShowCheckedModeBanner: false,
      theme: FroogTheme.buildDarkTheme(),
      themeMode: ThemeMode.dark,
      home: const HomeScreen(),
    );
  }
}
