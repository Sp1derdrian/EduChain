import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../widgets/language_selector.dart';
import 'analytics_screen.dart';
import 'catalog_screen.dart';
import 'certificates_screen.dart';
import 'instructor_deliveries_screen.dart';
import 'my_courses_screen.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.text('appTitle')),
        actions: [
          const LanguageSelector(),
          IconButton(
            tooltip: strings.text('logout'),
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: IndexedStack(index: selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: destinations,
      ),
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
