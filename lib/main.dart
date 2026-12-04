import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:projeto_tg/services/auth_service.dart';
import 'package:projeto_tg/screens/login_screen.dart';
import 'package:projeto_tg/screens/register_screen.dart';
import 'package:projeto_tg/screens/main_screen.dart';
import 'package:projeto_tg/screens/calculator_screen.dart';
import 'package:projeto_tg/screens/account_settings_screen.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final prefs = await SharedPreferences.getInstance();
  final bool isDisguiseActive = prefs.getBool('disguise_active') ?? false;

  if (kIsWeb) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyCCxd5klOnBnROMgZxdW3IIzyB3Z3PFABY",
        authDomain: "projeto-tg-c98c9.firebaseapp.com",
        projectId: "projeto-tg-c98c9",
        storageBucket: "projeto-tg-c98c9.firebasestorage.app",
        messagingSenderId: "1061115790011",
        appId: "1:1061115790011:web:92b1861758676cd5399f9e",
        measurementId: "G-K6TEHD13EF",
      ),
    );
  } else {
    await Firebase.initializeApp();
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: PanicButtonApp(startWithDisguise: isDisguiseActive),
    ),
  );
}

class PanicButtonApp extends StatelessWidget {
  final bool startWithDisguise;
  const PanicButtonApp({super.key, this.startWithDisguise = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Botão de Pânico',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F172A), // Slate 900 (Segurança/Autoridade)
          primary: const Color(0xFF0F172A),
          secondary: const Color(0xFF3B82F6), // Azul moderno
          error: const Color(0xFFDC3545), // Vermelho Alerta
          surface: Colors.white,
          background: const Color(0xFFF0F4F8), // Gelo suave do dashboard
        ),
        scaffoldBackgroundColor: const Color(0xFFF0F4F8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F172A),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 2),
          ),
          labelStyle: const TextStyle(color: Color(0xFF64748B)),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: Color(0xFF3B82F6),
          unselectedItemColor: Color(0xFF94A3B8),
          elevation: 10,
        ),
      ),
      home: startWithDisguise ? const CalculatorScreen() : const AuthWrapper(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const MainScreen(),
        '/calculator': (context) => const CalculatorScreen(),
        '/account_settings': (context) => const AccountSettingsScreen(),
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    
    return StreamBuilder(
      stream: authService.userStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) {
          return const MainScreen();
        }
        return const LoginScreen();
      },
    );
  }
}
