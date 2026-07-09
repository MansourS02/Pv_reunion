import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'screens/accueil_screen.dart';
import 'screens/nouvelle_reunion_screen.dart';
import 'screens/seance_screen.dart';
import 'screens/pv_screen.dart';
import 'screens/parametres_screen.dart';
import 'app_colors.dart';

void main() {
  // Obligatoire avec flutter_native_splash :
  // on garde le splash affiché pendant l'initialisation async.
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  runApp(const PvReunionApp());
}

class PvReunionApp extends StatefulWidget {
  const PvReunionApp({super.key});

  @override
  State<PvReunionApp> createState() => _PvReunionAppState();
}

class _PvReunionAppState extends State<PvReunionApp> {
  @override
  void initState() {
    super.initState();
    _init();
  }

  /// Simule un court chargement (ou fais ici tes initialisations réelles
  /// : ouverture DB, chargement prefs, etc.) puis retire le splash.
  Future<void> _init() async {
    // Optionnel : attendre que la base SQLite soit "touchée" une première
    // fois pour que le splash ne disparaisse pas avant que l'appli soit prête.
    await Future.delayed(const Duration(milliseconds: 1500));
    FlutterNativeSplash.remove();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PV de Réunion',
      debugShowCheckedModeBanner: false,

      // ── Thème clair ──────────────────────────────────────────────────
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          onPrimary: AppColors.onPrimary,
          secondary: AppColors.secondary,
          onSecondary: AppColors.onSecondary,
          surface: AppColors.surface,
          onSurface: AppColors.onSurface,
          error: AppColors.error,
          brightness: Brightness.light,
        ),

        scaffoldBackgroundColor: AppColors.background,

        // AppBar
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 2,
          centerTitle: false,
        ),

        // FloatingActionButton → couleur secondaire (doré)
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.secondary,
          foregroundColor: AppColors.onSecondary,
        ),

        // ElevatedButton
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),

        // Champs de saisie : bordure verte quand actif
        inputDecorationTheme: InputDecorationTheme(
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: AppColors.primary, width: 2),
            borderRadius: BorderRadius.circular(8),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: AppColors.divider),
            borderRadius: BorderRadius.circular(8),
          ),
          errorBorder: OutlineInputBorder(
            borderSide: BorderSide(color: AppColors.error),
            borderRadius: BorderRadius.circular(8),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderSide: BorderSide(color: AppColors.error, width: 2),
            borderRadius: BorderRadius.circular(8),
          ),
          labelStyle: TextStyle(color: AppColors.textSecond),
          floatingLabelStyle: TextStyle(color: AppColors.primary),
        ),

        // Cards
        cardTheme: CardThemeData(
          color: AppColors.surface,
          elevation: 1.5,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),

        dividerTheme: const DividerThemeData(color: AppColors.divider),
      ),

      initialRoute: '/',
      routes: {
        '/': (context) => const AccueilScreen(),
        '/nouvelle': (context) => const NouvelleReunionScreen(),
        '/seance': (context) => const SeanceScreen(),
        '/pv': (context) => const PvScreen(),
        '/parametres': (context) => const ParametresScreen(),
      },

      onUnknownRoute: (settings) => MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Page introuvable')),
          body: const Center(child: Text('404 — route inconnue')),
        ),
      ),
    );
  }
}