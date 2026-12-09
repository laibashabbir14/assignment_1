import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'services/order_notifier.dart';
import 'theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await ThemeController.load(); // apply the saved dark-mode choice at start
  await OrderNotifier.init(); // create the notification channel

  runApp(const ShopEaseApp());
}

const _coffee = Color(0xFF49372D);
const _caramel = Color(0xFFA66F4D);
const _cream = Color(0xFFF7F1E8);

ThemeData _buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: dark ? const Color(0xFF1C1713) : _cream,
    primaryColor: _coffee,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _coffee,
      brightness: brightness,
      primary: dark ? _caramel : _coffee,
      secondary: _caramel,
      surface: dark ? const Color(0xFF1C1713) : _cream,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: _coffee,
      foregroundColor: Colors.white,
      centerTitle: true,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: dark ? _caramel : _coffee,
        foregroundColor: Colors.white,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF2B241F) : Colors.white,
    ),
    useMaterial3: true,
  );
}

class ShopEaseApp extends StatelessWidget {
  const ShopEaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuild the whole app whenever the dark-mode switch changes.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, mode, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'ShopEase',
        theme: _buildTheme(Brightness.light),
        darkTheme: _buildTheme(Brightness.dark),
        themeMode: mode,
        home: const SplashScreen(),
      ),
    );
  }
}
