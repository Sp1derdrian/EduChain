import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/localization/app_localizations.dart';
import '../../domain/models/api_models.dart';

class CertificateDiplomaCard extends StatelessWidget {
  const CertificateDiplomaCard({required this.certificate, super.key});

  final CertificateRecord certificate;

  @override
  Widget build(BuildContext context) {
    final userName =
        '${certificate.user['nombre'] ?? ''} ${certificate.user['apellido'] ?? ''}'
            .trim();
    final strings = AppLocalizations.of(context);
    final issueDate = DateTime.tryParse(
      certificate.raw['fecha_emision'] as String? ?? '',
    );
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF172554), Color(0xFF312E81)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFC6A84A), width: 2),
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.workspace_premium,
            color: Color(0xFFFFD66B),
            size: 46,
          ),
          const SizedBox(height: 8),
          Text(
            strings.text('appTitle').toUpperCase(),
            style: const TextStyle(
              color: Colors.white70,
              letterSpacing: 3,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            strings.text('certificateOfAchievement'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: const Color(0xFFFFD66B),
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            userName.isEmpty ? 'Estudiante EduChain' : userName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            strings.text('successfullyCompleted'),
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 6),
          Text(
            certificate.course['titulo'] as String? ?? 'Curso',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            certificate.institution['nombre'] as String? ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
          if (issueDate != null) ...[
            const SizedBox(height: 6),
            Text(
              '${strings.text('issuedOn')} '
              '${DateFormat.yMMMMd(Localizations.localeOf(context).toString()).format(issueDate)}',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF047857),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.verified, color: Colors.white, size: 17),
                const SizedBox(width: 6),
                Text(
                  strings.text('verified'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'N.º ${certificate.number}',
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'SHA-256  ${_shortHash(certificate.hash)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'TX  ${_shortTx(certificate.transactionId)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      certificate.network,
                      style: const TextStyle(
                        color: Color(0xFFFFD66B),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (certificate.qrData.isNotEmpty)
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(5),
                  child: QrImageView(
                    data: certificate.qrData,
                    size: 82,
                    backgroundColor: Colors.white,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _shortHash(String value) => value.length > 24
      ? '${value.substring(0, 12)}…${value.substring(value.length - 8)}'
      : value;

  String _shortTx(String value) => value.length > 24
      ? '${value.substring(0, 12)}…${value.substring(value.length - 8)}'
      : value;
}
