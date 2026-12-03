import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';

class BlockchainAuditCard extends StatelessWidget {
  const BlockchainAuditCard({
    required this.certificateNumber,
    required this.hash,
    required this.transactionId,
    required this.network,
    required this.timestamp,
    required this.onVerify,
    this.isValid,
    this.isLoading = false,
    this.lastCheckedAt,
    super.key,
  });

  final String certificateNumber;
  final String hash;
  final String transactionId;
  final String network;
  final String timestamp;
  final bool? isValid;
  final bool isLoading;
  final String? lastCheckedAt;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final statusColor = isLoading
        ? colors.primary
        : isValid == null
        ? colors.outline
        : isValid!
        ? colors.tertiary
        : colors.error;
    final statusLabel = isLoading
        ? strings.text('auditInProgress')
        : isValid == null
        ? strings.text('auditNotRun')
        : isValid!
        ? strings.text('auditValid')
        : strings.text('auditInvalid');

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.account_tree_outlined, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    strings.text('blockchainAudit'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Icon(Icons.circle, size: 10, color: statusColor),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              statusLabel,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Divider(height: 24),
            _AuditValue(
              label: strings.text('auditCertificateIdentity'),
              value: certificateNumber,
            ),
            _AuditValue(
              label: strings.text('auditNetwork'),
              value: network,
            ),
            _AuditValue(
              label: strings.text('auditTransaction'),
              value: transactionId,
              monospace: true,
            ),
            _AuditValue(
              label: strings.text('auditHash'),
              value: hash,
              monospace: true,
            ),
            _AuditValue(
              label: strings.text('auditTimestamp'),
              value: timestamp,
            ),
            if (lastCheckedAt?.isNotEmpty == true)
              _AuditValue(
                label: strings.text('auditLastChecked'),
                value: lastCheckedAt!,
              ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.tonalIcon(
                onPressed: isLoading ? null : onVerify,
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.radar_outlined),
                label: Text(strings.text('auditVerifyNow')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditValue extends StatelessWidget {
  const _AuditValue({
    required this.label,
    required this.value,
    this.monospace = false,
  });

  final String label;
  final String value;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          SelectableText(
            value.isEmpty ? AppLocalizations.of(context).text('notAvailable') : value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontFamily: monospace ? 'monospace' : null,
              fontSize: monospace ? 12 : null,
            ),
          ),
        ],
      ),
    );
  }
}
