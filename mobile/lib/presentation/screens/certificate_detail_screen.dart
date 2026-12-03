import 'dart:async';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:screenshot/screenshot.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/platform/share_certificate_image.dart';
import '../../domain/models/api_models.dart';
import '../widgets/certificate_diploma_card.dart';

class CertificateDetailScreen extends StatefulWidget {
  const CertificateDetailScreen({required this.certificate, super.key});

  final JsonMap certificate;

  @override
  State<CertificateDetailScreen> createState() =>
      _CertificateDetailScreenState();
}

class _CertificateDetailScreenState extends State<CertificateDetailScreen> {
  final _screenshotController = ScreenshotController();
  bool _sharing = false;

  String _courseTitle(CertificateRecord certificate) =>
      certificate.course['titulo'] as String? ??
      AppLocalizations.of(context).text('course');

  String _shareMessage(CertificateRecord certificate) {
    final strings = AppLocalizations.of(context);
    return '${strings.text('certificateShareMessage')} '
        '${_courseTitle(certificate)}';
  }

  String _shareText(CertificateRecord certificate) =>
      '${_shareMessage(certificate)}\n${certificate.qrData}';

  Uri _linkedInShareUrl(CertificateRecord certificate) => Uri.https(
    'www.linkedin.com',
    '/sharing/share-offsite/',
    {'url': certificate.qrData},
  );

  Uri _linkedInProfileUrl(CertificateRecord certificate) =>
      Uri.https('www.linkedin.com', '/profile/add', {
        'startTask': 'CERTIFICATION_NAME',
        'name': _courseTitle(certificate),
        'organizationName':
            certificate.institution['nombre'] as String? ?? 'EduChain',
        'certUrl': certificate.qrData,
        'certId': certificate.number,
      });

  Uri _facebookShareUrl(CertificateRecord certificate) => Uri.https(
    'www.facebook.com',
    '/sharer/sharer.php',
    {'u': certificate.qrData, 'quote': _shareMessage(certificate)},
  );

  Uri _xShareUrl(CertificateRecord certificate) => Uri.https(
    'twitter.com',
    '/intent/tweet',
    {'text': _shareMessage(certificate), 'url': certificate.qrData},
  );

  Uri _whatsAppShareUrl(CertificateRecord certificate) =>
      Uri.https('wa.me', '/', {'text': _shareText(certificate)});

  void _showShareOptions(CertificateRecord certificate) {
    final strings = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                strings.text('shareCertificate'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _ShareAction(
                    label: strings.text('shareLinkedIn'),
                    icon: Icons.work_outline,
                    color: const Color(0xFF0A66C2),
                    onPressed: () => _closeAndRun(
                      sheetContext,
                      () => _openExternal(_linkedInShareUrl(certificate)),
                    ),
                  ),
                  _ShareAction(
                    label: strings.text('addLinkedInProfile'),
                    icon: Icons.workspace_premium_outlined,
                    color: const Color(0xFF0A66C2),
                    onPressed: () => _closeAndRun(
                      sheetContext,
                      () => _openExternal(_linkedInProfileUrl(certificate)),
                    ),
                  ),
                  _ShareAction(
                    label: strings.text('shareFacebook'),
                    icon: Icons.facebook,
                    color: const Color(0xFF1877F2),
                    onPressed: () => _closeAndRun(
                      sheetContext,
                      () => _openExternal(_facebookShareUrl(certificate)),
                    ),
                  ),
                  _ShareAction(
                    label: strings.text('shareX'),
                    icon: Icons.alternate_email,
                    color: Colors.black,
                    onPressed: () => _closeAndRun(
                      sheetContext,
                      () => _openExternal(_xShareUrl(certificate)),
                    ),
                  ),
                  _ShareAction(
                    label: strings.text('shareWhatsApp'),
                    icon: Icons.chat,
                    color: const Color(0xFF25D366),
                    onPressed: () => _closeAndRun(
                      sheetContext,
                      () => _openExternal(_whatsAppShareUrl(certificate)),
                    ),
                  ),
                  _ShareAction(
                    label: strings.text('shareInstagram'),
                    icon: Icons.camera_alt_outlined,
                    color: const Color(0xFFE4405F),
                    onPressed: () => _closeAndRun(
                      sheetContext,
                      () => _prepareInstagramShare(certificate),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _closeAndRun(
                  sheetContext,
                  () => _copyVerificationLink(certificate),
                ),
                icon: const Icon(Icons.link),
                label: Text(strings.text('copyVerificationLink')),
              ),
              OutlinedButton.icon(
                onPressed: () => _closeAndRun(
                  sheetContext,
                  () => _shareMoreOptions(certificate),
                ),
                icon: const Icon(Icons.ios_share),
                label: Text(strings.text('shareMoreOptions')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _closeAndRun(BuildContext sheetContext, Future<void> Function() action) {
    Navigator.of(sheetContext).pop();
    unawaited(action());
  }

  Future<void> _openExternal(Uri uri) async {
    setState(() => _sharing = true);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (!opened) _showShareFailure();
    } catch (error) {
      if (!mounted) return;
      _showShareFailure();
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _copyVerificationLink(CertificateRecord certificate) async {
    setState(() => _sharing = true);
    try {
      await Clipboard.setData(ClipboardData(text: certificate.qrData));
      if (!mounted) return;
      _showShareMessage(AppLocalizations.of(context).text('linkCopied'));
    } catch (error) {
      if (!mounted) return;
      _showShareFailure();
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _prepareInstagramShare(CertificateRecord certificate) async {
    setState(() => _sharing = true);
    try {
      final bytes = await _screenshotController.capture(pixelRatio: 2);
      if (!mounted) return;
      if (bytes == null) throw StateError('Certificate image capture failed.');

      final safeNumber = certificate.number.replaceAll(
        RegExp(r'[^A-Za-z0-9_-]'),
        '_',
      );
      await FileSaver.instance.saveFile(
        name: 'certificate-$safeNumber',
        bytes: bytes,
        fileExtension: 'png',
        mimeType: MimeType.png,
      );
      if (!mounted) return;

      await Clipboard.setData(
        ClipboardData(
          text:
              '${_shareText(certificate)}\n'
              '${AppLocalizations.of(context).text('certificateNumber')}: '
              '${certificate.number}',
        ),
      );
      if (!mounted) return;
      final strings = AppLocalizations.of(context);
      _showShareMessage(strings.text('instagramReady'));

      final opened = await launchUrl(
        Uri.https('www.instagram.com', '/'),
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!opened) _showShareFailure();
    } catch (error) {
      if (!mounted) return;
      _showShareFailure();
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _shareMoreOptions(CertificateRecord certificate) async {
    setState(() => _sharing = true);
    try {
      final bytes = await _screenshotController.capture(pixelRatio: 2);
      if (!mounted) return;
      if (bytes == null) throw StateError('Certificate image capture failed.');
      await shareCertificateImage(
        bytes: bytes,
        text: _shareText(certificate),
        fileName: 'certificate-${certificate.number}.png',
      );
      if (!mounted) return;
    } catch (error) {
      if (!mounted) return;
      _showShareFailure();
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _showShareFailure() {
    _showShareMessage(AppLocalizations.of(context).text('shareFailed'));
  }

  void _showShareMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final certificate = CertificateRecord(raw: widget.certificate);
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.text('certificates'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Screenshot(
            controller: _screenshotController,
            child: CertificateDiplomaCard(certificate: certificate),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _sharing ? null : () => _showShareOptions(certificate),
            icon: _sharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.ios_share),
            label: Text(strings.text('shareAchievement')),
          ),
          const SizedBox(height: 12),
          SelectableText(certificate.qrData),
        ],
      ),
    );
  }
}

class _ShareAction extends StatelessWidget {
  const _ShareAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color.withValues(alpha: 0.6)),
    ),
    icon: Icon(icon, color: color),
    label: Text(label),
  );
}
