import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/locale_provider.dart';
import '../providers/auth_provider.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<LocaleProvider>(
      builder: (context, provider, _) => PopupMenuButton<String>(
        tooltip: 'Language',
        icon: const Icon(Icons.language),
        onSelected: (code) async {
          try {
            await provider.setLanguage(
              code,
              isAuthenticated: context.read<AuthProvider>().isAuthenticated,
            );
          } catch (error) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(error.toString())));
          }
        },
        itemBuilder: (context) => const [
          PopupMenuItem(value: 'es', child: Text('Español')),
          PopupMenuItem(value: 'en', child: Text('English')),
          PopupMenuItem(value: 'fr', child: Text('Français')),
          PopupMenuItem(value: 'pt', child: Text('Português')),
        ],
      ),
    );
  }
}
