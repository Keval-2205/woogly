import 'package:flutter/material.dart' as legacy show DefaultMaterialLocalizations;
import 'package:material_ui/material_ui.dart';

import 'screens/login.dart';
import 'screens/register.dart';

void main() => runApp(const MainApp());

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Woogly',
    // Needed by packages that still use Flutter's built-in Material widgets
    localizationsDelegates: const [legacy.DefaultMaterialLocalizations.delegate],
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff146b70)),
      scaffoldBackgroundColor: const Color(0xfff3f6f8),
      inputDecorationTheme: const InputDecorationThemeData(
        border: OutlineInputBorder(),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(minimumSize: const Size(64, 48)),
      ),
    ),
    routes: {'/': (_) => const Login(), '/register': (_) => const Register()},
  );
}
