import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/localization/locale_provider.dart';
import '../../core/theme/theme_provider.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'main_shell.dart';

class EduChainApp extends StatelessWidget {
  const EduChainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<LocaleProvider, ThemeProvider>(
      builder: (context, localeProvider, themeProvider, _) => MaterialApp(
        title: 'EduChain',
        debugShowCheckedModeBanner: false,
        locale: localeProvider.locale,
        themeMode: themeProvider.themeMode,
        themeAnimationDuration: const Duration(milliseconds: 320),
        theme: _buildTheme(Brightness.light),
        darkTheme: _buildTheme(Brightness.dark),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Consumer<AuthProvider>(
          builder: (context, auth, _) {
            if (auth.initializing) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return auth.isAuthenticated
                ? const MainShell()
                : const LoginScreen();
          },
        ),
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF4F46E5),
      brightness: brightness,
    ).copyWith(
      primary: isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4338CA),
      onPrimary: isDark ? const Color(0xFF1E1B4B) : Colors.white,
      secondary: isDark ? const Color(0xFF34D399) : const Color(0xFF047857),
      onSecondary: isDark ? const Color(0xFF052E16) : Colors.white,
      tertiary: isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      onTertiary: isDark ? const Color(0xFF422006) : Colors.white,
      surface: isDark ? const Color(0xFF111827) : Colors.white,
      surfaceContainerHighest:
          isDark ? const Color(0xFF273449) : const Color(0xFFE8EAF6),
      onSurface: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827),
      onSurfaceVariant:
          isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
      outlineVariant:
          isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          isDark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC),
      appBarTheme: AppBarTheme(
        backgroundColor:
            isDark ? const Color(0xFF0B1120) : const Color(0xFFFFFFFF),
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
