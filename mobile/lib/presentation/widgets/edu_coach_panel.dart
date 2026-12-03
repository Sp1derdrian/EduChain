import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';

class EduCoachPanel extends StatelessWidget {
  const EduCoachPanel({required this.suggestions, super.key});

  final List<String> suggestions;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      color: colors.secondaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ExpansionTile(
        leading: Icon(
          Icons.auto_awesome,
          color: colors.onSecondaryContainer,
        ),
        title: Text(
          strings.text('eduCoachTitle'),
          style: TextStyle(
            color: colors.onSecondaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          strings.text('eduCoachHint'),
          style: TextStyle(color: colors.onSecondaryContainer),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        children: [
          for (final suggestion in suggestions)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: colors.onSecondaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      suggestion,
                      style: TextStyle(color: colors.onSecondaryContainer),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
