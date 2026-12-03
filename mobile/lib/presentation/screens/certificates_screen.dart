import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';
import '../widgets/async_state.dart';
import 'certificate_detail_screen.dart';

class CertificatesScreen extends StatefulWidget {
  const CertificatesScreen({super.key});

  @override
  State<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends State<CertificatesScreen> {
  List<JsonMap> _certificates = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _certificates = await context
          .read<EducationRepository>()
          .getMyCertificates();
    } catch (error) {
      _error = readableError(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    if (_loading && _certificates.isEmpty) return const LoadingView();
    if (_error != null && _certificates.isEmpty) {
      return ErrorView(message: _error!, onRetry: _load);
    }
    if (_certificates.isEmpty) {
      return Center(child: Text(strings.text('noData')));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _certificates.length,
        itemBuilder: (context, index) {
          final certificate = CertificateRecord(raw: _certificates[index]);
          return Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFD1FAE5),
                child: Icon(Icons.workspace_premium, color: Color(0xFF047857)),
              ),
              title: Text(
                certificate.course['titulo'] as String? ?? 'Certificado',
              ),
              subtitle: Text('${certificate.number}\n${certificate.network}'),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CertificateDetailScreen(
                    certificate: _certificates[index],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
