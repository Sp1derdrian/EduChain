import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/localization/app_localizations.dart';
import '../../domain/models/api_models.dart';

class CourseOfferCard extends StatelessWidget {
  const CourseOfferCard({
    required this.offer,
    required this.onTap,
    this.onEdit,
    this.recommended = false,
    super.key,
  });

  final CourseOffer offer;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final bool recommended;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final price = NumberFormat.currency(
      locale: Localizations.localeOf(context).toLanguageTag(),
      name: offer.currency,
    ).format(offer.price);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(child: Icon(Icons.menu_book_rounded)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      offer.level,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Text(
                    price,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              if (recommended) ...[
                const SizedBox(height: 8),
                Chip(
                  avatar: const Icon(Icons.auto_awesome, size: 17),
                  label: Text(strings.text('recommendedForYou')),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
                  side: BorderSide.none,
                ),
              ],
              const SizedBox(height: 12),
              Text(offer.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                offer.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.account_balance_outlined, size: 17),
                  const SizedBox(width: 6),
                  Expanded(child: Text(offer.institution)),
                  const Icon(Icons.schedule_outlined, size: 17),
                  const SizedBox(width: 4),
                  Text('${offer.durationHours} h'),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (onEdit != null)
                    IconButton(
                      tooltip: strings.text('editCourse'),
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  Text(
                    strings.text('details'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
