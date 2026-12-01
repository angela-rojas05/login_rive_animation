import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:login_rive_animation/screens/login_screen.dart';

Future<void> main() async {
  // Encender el puente nativo antes de usar Firebase
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar Firebase:
  // - En Web usa las credenciales de firebase_options.dart
  // - En Android usa google-services.json automáticamente (evita error duplicate-app)
  if (Firebase.apps.isEmpty) {
    if (kIsWeb) {
      await Firebase.initializeApp(options: firebaseOptions);
    } else {
      await Firebase.initializeApp();
    }
  }
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Sistema de diseño BodegaPro (Google Stitch)
    const primaryTeal = Color(0xFF0F766E);
    const backgroundSlate = Color(0xFFF8FAFC);
    const onSurfaceDark = Color(0xFF0F172A);
    const mutedSlate = Color(0xFF64748B);
    const outlineVariant = Color(0xFFE2E8F0);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BodegaPro',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: backgroundSlate,
        colorScheme: const ColorScheme.light(
          primary: primaryTeal,
          onPrimary: Colors.white,
          primaryContainer: Color(0xFFCCFBF1),
          onPrimaryContainer: primaryTeal,
          secondary: Color(0xFF475569),
          onSecondary: Colors.white,
          surface: Colors.white,
          onSurface: onSurfaceDark,
          outline: Color(0xFFCBD5E1),
          outlineVariant: outlineVariant,
          error: Color(0xFFDC2626),
        ),
        appBarTheme: const AppBarTheme(
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          backgroundColor: Colors.white,
          foregroundColor: onSurfaceDark,
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          hintStyle: const TextStyle(color: mutedSlate, fontSize: 14),
          labelStyle: const TextStyle(color: mutedSlate, fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: primaryTeal, width: 1.5),
          ),
          prefixIconColor: mutedSlate,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryTeal,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: onSurfaceDark,
            backgroundColor: Colors.white,
            side: const BorderSide(color: outlineVariant),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: primaryTeal),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: outlineVariant),
          ),
        ),
      ),
      home: const LoginScreen(),
    );
  }
}
