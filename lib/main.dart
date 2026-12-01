import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:southsea_cinema/constants.dart';
// import 'package:southsea_cinema/views/home_view.dart';
// import 'package:southsea_cinema/screens/movie_listing.dart';
import 'package:southsea_cinema/screens/menu_screen.dart';
import 'package:southsea_cinema/screens/basket_screen.dart';
import 'package:southsea_cinema/screens/settings_screen.dart';

bool isSupportedPlatform() {
  if (kIsWeb) {
    return false;
  }
  if (defaultTargetPlatform == TargetPlatform.android) {
    return true;
  }
  return false;
}

void main() {
  if (isSupportedPlatform()) {
    runApp(const SouthseaCinemaApp());
  } else {
    runApp(const UnsupportedPlatformApp());
  }
}

class SouthseaCinemaApp extends StatefulWidget {
  const SouthseaCinemaApp({super.key});

  @override
  State<SouthseaCinemaApp> createState() {
    return _SouthseaCinemaAppState();
  }
}

class _SouthseaCinemaAppState extends State<SouthseaCinemaApp> {
  bool _darkMode = true;

  @override
  void initState() {
    super.initState();
    _loadThemeSetting();
  }

  Future<void> _loadThemeSetting() async {
    final SharedPreferencesAsync prefs = SharedPreferencesAsync();
    final bool? savedDarkMode = await prefs.getBool(prefDarkMode);
    if (savedDarkMode == null) {
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _darkMode = savedDarkMode;
    });
  }

  void _changeDarkMode(bool darkMode) {
    setState(() {
      _darkMode = darkMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeMode themeMode;
    if (_darkMode) {
      themeMode = ThemeMode.dark;
    } else {
      themeMode = ThemeMode.light;
    }

    return MaterialApp(
      title: appTitle,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: cinemaBrand,
          primary: cinemaBrandDark,
          surface: cinemaLightSurface,
          onSurface: cinemaFontDark,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: cinemaLightBackground,
        appBarTheme: AppBarTheme(
          backgroundColor: cinemaLightSurface,
          iconTheme: const IconThemeData(color: cinemaBrandDark),
          titleTextStyle: cinemaHeaderStyle.copyWith(color: cinemaFontDark),
          elevation: 0,
        ),
        cardTheme: const CardThemeData(color: cinemaLightSurface),
        drawerTheme: const DrawerThemeData(
          backgroundColor: cinemaLightBackground,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: cinemaBrand,
          primary: cinemaBrand,
          surface: cinemaSurface,
          onSurface: cinemaFontWhite,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: cinemaBackground,
        appBarTheme: AppBarTheme(
          backgroundColor: cinemaSurface,
          iconTheme: const IconThemeData(color: cinemaBrand),
          titleTextStyle: cinemaHeaderStyle.copyWith(color: cinemaFontWhite),
          elevation: 0,
        ),
        cardTheme: const CardThemeData(color: cinemaSurface),
        drawerTheme: const DrawerThemeData(
          backgroundColor: cinemaBackground,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const MovieScreen(),
        '/basket': (context) => const BasketScreen(),
        '/settings': (context) =>
            SettingsScreen(onDarkModeChanged: _changeDarkMode),
        // '/listing': (context) => const MovieListing(),
      },
    );
  }
}

class UnsupportedPlatformApp extends StatelessWidget {
  const UnsupportedPlatformApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'This app saves bookings with SQLite and is set up to run on '
              'Android only. Stop the app and run it on an Android emulator '
              'or device instead.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
