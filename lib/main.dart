import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'viewmodels/main_view_model.dart';
import 'ui/main_screen.dart';
import 'ui/login_screen.dart';
import 'ui/intro_screen.dart';
import 'ui/settings_screen.dart'; // NEW: Required for the Settings Route

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const GahaApp());
}

class GahaApp extends StatefulWidget {
  const GahaApp({super.key});

  @override
  State<GahaApp> createState() => _GahaAppState();
}

class _GahaAppState extends State<GahaApp> {
  // Authentication State
  bool _isLoggedIn = FirebaseAuth.instance.currentUser != null;

  // Intro State
  bool? _seenIntro; // Null means "loading"

  @override
  void initState() {
    super.initState();
    _checkIntroStatus();
  }

  Future<void> _checkIntroStatus() async {
    const storage = FlutterSecureStorage();
    String? value = await storage.read(key: 'seen_intro');

    setState(() {
      _seenIntro = value == 'true';
    });
  }

  Future<void> _markIntroComplete() async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'seen_intro', value: 'true');
    setState(() {
      _seenIntro = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => MainViewModel())],
      child: MaterialApp(
        title: 'GAHA Auth',
        debugShowCheckedModeBanner: false,

        // --- NEW GAHA PURPLE THEME ---
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6A0572), // Deep Purple
            primary: const Color(0xFF6A0572),
            secondary: const Color(0xFFAB81CD),
            surface: const Color(0xFFF3E5F5),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF6A0572), width: 2),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6A0572),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF6A0572),
            iconTheme: IconThemeData(color: Color(0xFF6A0572)),
          ),
        ),

        // --- ROUTES (NEW) ---
        // These are required for Navigator.pushNamed to work
        routes: {
          // 1. Login Route: Used when "Logging Out"
          '/login': (context) => LoginScreen(
                onLoginSuccess: () {
                  // When logging in via this route, push to home
                  Navigator.of(context).pushReplacementNamed('/home');
                },
              ),

          // 2. Home Route: The main dashboard
          '/home': (context) => MainScreen(
                onLogout: () {
                  // Fallback logout navigation
                  Navigator.of(context).pushReplacementNamed('/login');
                },
              ),

          // 3. Settings Route: Where Backup/Restore/Logout lives
          '/settings': (context) => const SettingsScreen(),
        },

        // --- INITIAL STARTUP LOGIC ---
        // This handles what happens when the app FIRST opens.
        // Once the app is running, we switch to using the 'routes' above.
        home: _seenIntro == null
            ? const Scaffold(
                body: Center(child: CircularProgressIndicator())) // Loading
            : !_seenIntro!
                ? IntroScreen(onFinish: _markIntroComplete) // Show Intro
                : _isLoggedIn
                    ? MainScreen(
                        // Update local state if we are just starting up
                        onLogout: () => setState(() => _isLoggedIn = false))
                    : LoginScreen(
                        // Update local state if we are just starting up
                        onLoginSuccess: () =>
                            setState(() => _isLoggedIn = true)),
      ),
    );
  }
}
