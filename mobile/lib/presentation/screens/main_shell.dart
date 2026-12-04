import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/theme_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/language_selector.dart';
import 'analytics_screen.dart';
import 'catalog_screen.dart';
import 'certificates_screen.dart';
import 'instructor_deliveries_screen.dart';
import 'my_courses_screen.dart';
import 'profile_screen.dart';
import 'verify_certificate_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  Future<void> _logout() async {
    try {
      await context.read<AuthProvider>().logout();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final profile = context.watch<AuthProvider>().profile;
    final themeProvider = context.watch<ThemeProvider>();
    final isStudent = profile?.isStudent ?? true;
    final isInstructor = profile?.isInstructor ?? false;
    final pages = isStudent
        ? <Widget>[
            const CatalogScreen(),
            const MyCoursesScreen(),
            const AnalyticsScreen(),
            const CertificatesScreen(),
            const VerifyCertificateScreen(),
          ]
        : <Widget>[
            const CatalogScreen(),
            const AnalyticsScreen(),
            const VerifyCertificateScreen(),
          ];
    final destinations = isStudent
        ? <NavigationDestination>[
            _destination(
              Icons.menu_book_outlined,
              Icons.menu_book,
              strings.text('catalog'),
            ),
            _destination(
              Icons.school_outlined,
              Icons.school,
              strings.text('myCourses'),
            ),
            _destination(
              Icons.insights_outlined,
              Icons.insights,
              strings.text('analytics'),
            ),
            _destination(
              Icons.workspace_premium_outlined,
              Icons.workspace_premium,
              strings.text('certificates'),
            ),
            _destination(
              Icons.verified_outlined,
              Icons.verified,
              strings.text('verify'),
            ),
          ]
        : <NavigationDestination>[
            _destination(
              Icons.menu_book_outlined,
              Icons.menu_book,
              strings.text('catalog'),
            ),
            _destination(
              Icons.insights_outlined,
              Icons.insights,
              strings.text('analytics'),
            ),
            _destination(
              Icons.verified_outlined,
              Icons.verified,
              strings.text('verify'),
            ),
          ];
    if (isInstructor) {
      pages.insert(1, const InstructorDeliveriesScreen());
      destinations.insert(
        1,
        _destination(
          Icons.fact_check_outlined,
          Icons.fact_check,
          strings.text('instructorDeliveries'),
        ),
      );
    }
    final selectedIndex = _index.clamp(0, pages.length - 1).toInt();
    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 840;
        final extendedRail = constraints.maxWidth >= 1200;
        return Scaffold(
          appBar: AppBar(
            title: Text(strings.text('appTitle')),
            actions: [
              IconButton(
                tooltip: strings.text(
                  themeProvider.isDark
                      ? 'switchToLightTheme'
                      : 'switchToDarkTheme',
                ),
                onPressed: themeProvider.toggle,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  transitionBuilder: (child, animation) => RotationTransition(
                    turns: Tween<double>(
                      begin: 0.75,
                      end: 1,
                    ).animate(animation),
                    child: ScaleTransition(scale: animation, child: child),
                  ),
                  child: Icon(
                    themeProvider.isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    key: ValueKey(themeProvider.isDark),
                  ),
                ),
              ),
              IconButton(
                tooltip: strings.text('profile'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileScreen(),
                  ),
                ),
                icon: const Icon(Icons.account_circle_outlined),
              ),
              const LanguageSelector(),
              IconButton(
                tooltip: strings.text('logout'),
                onPressed: _logout,
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: Row(
            children: [
              if (useRail)
                NavigationRail(
                  extended: extendedRail,
                  labelType: extendedRail
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.selected,
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) =>
                      setState(() => _index = index),
                  destinations: [
                    for (final destination in destinations)
                      NavigationRailDestination(
                        icon: destination.icon,
                        selectedIcon: destination.selectedIcon,
                        label: Text(destination.label),
                      ),
                  ],
                ),
              Expanded(
                child: IndexedStack(index: selectedIndex, children: pages),
              ),
            ],
          ),
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) =>
                      setState(() => _index = index),
                  destinations: destinations,
                ),
        );
      },
    );
  }

  NavigationDestination _destination(
    IconData icon,
    IconData selectedIcon,
    String label,
  ) => NavigationDestination(
    icon: Icon(icon),
    selectedIcon: Icon(selectedIcon),
    label: label,
  );
}
