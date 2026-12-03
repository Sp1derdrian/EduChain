import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';
import '../widgets/async_state.dart';
import '../widgets/blockchain_audit_card.dart';

class VerifyCertificateScreen extends StatefulWidget {
  const VerifyCertificateScreen({super.key});

  @override
  State<VerifyCertificateScreen> createState() =>
      _VerifyCertificateScreenState();
}

class _VerifyCertificateScreenState extends State<VerifyCertificateScreen> {
  final _number = TextEditingController();
  JsonMap? _result;
  bool _loading = false;
  String? _error;
  String? _lastVerifiedAt;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final number = _number.text.trim();
    final strings = AppLocalizations.of(context);
    if (number.isEmpty) {
      setState(() => _error = strings.text('enterCertificateNumber'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final repository = context.read<EducationRepository>();
      final result = await repository.verifyCertificate(number);
      if (!mounted) return;
      setState(() {
        _result = result;
        _lastVerifiedAt = DateTime.now().toLocal().toString();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = readableError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final result = _result;
    final found = result?['encontrado'] == true;
    final valid = result?['valido'] == true;
    final certificate = asJsonMap(result?['certificado']);
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.verified_user_outlined, size: 46),
                const SizedBox(height: 10),
                Text(
                  strings.text('verifyCertificate'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _number,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: strings.text('certificateNumber'),
                    prefixIcon: const Icon(Icons.confirmation_number_outlined),
                  ),
                  onSubmitted: (_) => _verify(),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _loading ? null : _verify,
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(strings.text('verifyCertificate')),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (result != null) ...[
          const SizedBox(height: 16),
          Card(
            color: found && valid
                ? colors.tertiaryContainer
                : colors.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        found && valid ? Icons.verified : Icons.gpp_bad,
                        color: found && valid
                            ? colors.onTertiaryContainer
                            : colors.onErrorContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          found && valid
                              ? strings.text('certificateValid')
                              : strings.text('certificateInvalid'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          BlockchainAuditCard(
            certificateNumber:
                certificate['numero_certificado'] as String? ?? _number.text,
            hash: certificate['hash_sha256'] as String? ?? '',
            transactionId: certificate['blockchain_tx_id'] as String? ?? '',
            network: certificate['blockchain_red'] as String? ?? '',
            timestamp: '${certificate['timestamp_blockchain'] ?? ''}',
            isValid: found && valid,
            isLoading: _loading,
            lastCheckedAt: _lastVerifiedAt,
            onVerify: _verify,
          ),
        ],
      ],
    );
  }
}
