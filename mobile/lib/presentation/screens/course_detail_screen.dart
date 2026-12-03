import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/localization/locale_provider.dart';
import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';
import '../providers/auth_provider.dart';
import '../providers/courses_provider.dart';
import '../widgets/async_state.dart';
import 'checkout_modal.dart';
import 'course_progress_screen.dart';
import 'create_course_screen.dart';

class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({required this.offerId, super.key});

  final int offerId;

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  CourseOffer? _offer;
  String? _error;
  bool _loading = true;
  String? _appliedLocaleCode;

  @override
  void initState() {
    super.initState();
    _appliedLocaleCode = context.read<LocaleProvider>().locale.languageCode;
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = context.watch<LocaleProvider>().locale.languageCode;
    if (_appliedLocaleCode == code) return;
    _appliedLocaleCode = code;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final offer = await context.read<CoursesProvider>().loadOfferDetail(
        widget.offerId,
      );
      if (mounted) setState(() => _offer = offer);
    } catch (error) {
      if (mounted) setState(() => _error = readableError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _checkout() async {
    final offer = _offer;
    if (offer == null) return;
    final result = await showModalBottomSheet<JsonMap>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => CheckoutModal(
        offer: offer,
        repository: context.read<EducationRepository>(),
        cardholderName: context.read<AuthProvider>().profile?.fullName ?? '',
      ),
    );
    if (!mounted || result == null) return;
    final courses = context.read<CoursesProvider>();
    String? refreshError;
    try {
      await Future.wait([courses.loadMyCourses(), courses.loadOffers()]);
    } catch (error) {
      refreshError = readableError(error);
    }
    if (!mounted) return;
    final enrollmentId = (result['id'] as num?)?.toInt();
    EnrollmentRecord? enrollment;
    for (final item in courses.enrollments) {
      if (item.id == enrollmentId) {
        enrollment = item;
        break;
      }
    }
    final transaction = asJsonMap(result['transaccion_pago']);
    final reference =
        transaction['id_transaccion_gateway'] as String? ??
        '${transaction['id'] ?? ''}';
    final strings = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        content: Text(
          '${strings.text('paymentConfirmed')} '
          '${strings.text('transactionReference')}: $reference'
          '${refreshError == null ? '' : ' · $refreshError'}',
        ),
        action: enrollment == null
            ? null
            : SnackBarAction(
                label: strings.text('openUnlockedCourse'),
                onPressed: () {
                  if (!mounted) return;
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          CourseProgressScreen(enrollment: enrollment!.raw),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _editCourse(int courseId) async {
    final strings = AppLocalizations.of(context);
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CreateCourseScreen(courseId: courseId),
      ),
    );
    if (!mounted || updated != true) return;
    final courses = context.read<CoursesProvider>();
    try {
      await Future.wait([_load(), courses.loadOffers()]);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.text('courseUpdated'))));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(readableError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final profile = context.watch<AuthProvider>().profile;
    final canEnroll = profile?.isStudent == true;
    final canEdit = profile?.isInstructor == true;
    if (_loading) {
      return Scaffold(appBar: AppBar(), body: const LoadingView());
    }
    if (_error != null || _offer == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          message: _error ?? strings.text('noData'),
          onRetry: _load,
        ),
      );
    }
    final offer = _offer!;
    final course = offer.course;
    final institution = asJsonMap(course['institucion']);
    return Scaffold(
      appBar: AppBar(title: Text(strings.text('course'))),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Chip(label: Text(offer.level)),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          offer.title,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      if (canEdit) ...[
                        const SizedBox(width: 8),
                        IconButton.filled(
                          tooltip: strings.text('editCourse'),
                          style: IconButton.styleFrom(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primary,
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .onPrimary,
                          ),
                          onPressed: () =>
                              _editCourse((course['id'] as num).toInt()),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(offer.description),
                  const SizedBox(height: 14),
                  _detailLine(
                    Icons.account_balance_outlined,
                    '${strings.text('institution')}: ${institution['nombre'] ?? ''}',
                  ),
                  _detailLine(
                    Icons.schedule_outlined,
                    '${offer.durationHours} h · ${course['creditos'] ?? 0} créditos',
                  ),
                  _detailLine(
                    Icons.payments_outlined,
                    '${offer.price} ${offer.currency}',
                  ),
                  if (course['objetivos'] != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      strings.text('objectives'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(course['objetivos'] as String),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            strings.text('activities'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          for (final module in offer.modules)
            Card(
              child: ExpansionTile(
                title: Text(module['titulo'] as String? ?? ''),
                subtitle: Text(module['descripcion'] as String? ?? ''),
                children: [
                  for (final activity in asJsonList(module['actividades']))
                    ListTile(
                      leading: const Icon(Icons.task_alt_outlined),
                      title: Text(activity['titulo'] as String? ?? ''),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (activity['descripcion'] != null)
                            Text(activity['descripcion'] as String),
                          for (final resource in asJsonList(
                            activity['recursos'],
                          ))
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.link, size: 18),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          resource['titulo'] as String? ??
                                              strings.text('resources'),
                                        ),
                                        if (resource['url'] != null)
                                          SelectableText(
                                            resource['url'] as String,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (offer.agreements.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              strings.text('legalAgreement'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            for (final link in offer.agreements)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text(
                    asJsonMap(link['acuerdoLegal'])['nombre'] as String? ?? '',
                  ),
                  subtitle: Text(
                    '${asJsonMap(link['acuerdoLegal'])['tipo'] ?? ''} · '
                    '${asJsonMap(link['acuerdoLegal'])['numero_oficial'] ?? ''}',
                  ),
                ),
              ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: canEnroll ? _checkout : null,
            icon: const Icon(Icons.school_outlined),
            label: Text(strings.text('enroll')),
          ),
        ],
      ),
    );
  }

  Widget _detailLine(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
