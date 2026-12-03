import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player/youtube_player.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/localization/locale_provider.dart';
import '../../core/api_config.dart';
import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';
import '../providers/auth_provider.dart';
import '../providers/courses_provider.dart';
import '../widgets/async_state.dart';
import '../widgets/celebration_dialog.dart';
import '../widgets/edu_coach_panel.dart';
import 'certificate_detail_screen.dart';

class CourseProgressScreen extends StatefulWidget {
  const CourseProgressScreen({required this.enrollment, super.key});

  final JsonMap enrollment;

  @override
  State<CourseProgressScreen> createState() => _CourseProgressScreenState();
}

class _CourseProgressScreenState extends State<CourseProgressScreen> {
  late EnrollmentRecord _enrollment;
  CourseOffer? _offer;
  bool _loading = true;
  bool _issuing = false;
  String? _error;
  String? _appliedLocaleCode;

  @override
  void initState() {
    super.initState();
    _enrollment = EnrollmentRecord(raw: widget.enrollment);
    _appliedLocaleCode = context.read<LocaleProvider>().locale.languageCode;
    _loadOffer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = context.watch<LocaleProvider>().locale.languageCode;
    if (_appliedLocaleCode == code) return;
    _appliedLocaleCode = code;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reloadLocalizedContent();
    });
  }

  Future<void> _reloadLocalizedContent() async {
    final courses = context.read<CoursesProvider>();
    try {
      await courses.loadMyCourses();
      if (!mounted) return;
      for (final enrollment in courses.enrollments) {
        if (enrollment.id == _enrollment.id) {
          setState(() => _enrollment = enrollment);
          break;
        }
      }
      final offer = await courses.loadOfferDetail(_enrollment.offerId);
      if (!mounted) return;
      setState(() {
        _offer = offer;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = readableError(error));
    }
  }

  Future<void> _loadOffer() async {
    final courses = context.read<CoursesProvider>();
    try {
      await courses.loadMyCourses();
      if (!mounted) return;
      for (final enrollment in courses.enrollments) {
        if (enrollment.id == _enrollment.id) {
          _enrollment = enrollment;
          break;
        }
      }
      final offer = await courses.loadOfferDetail(_enrollment.offerId);
      if (!mounted) return;
      setState(() => _offer = offer);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = readableError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit(
    int activityId,
    String response,
    Uint8List? fileBytes,
    String? fileName,
  ) async {
    final wasEligible = _isCertificateEligible();
    final courses = context.read<CoursesProvider>();
    try {
      final result = await courses.submitActivity(
        _enrollment.id,
        activityId: activityId,
        response: response,
        fileBytes: fileBytes,
        fileName: fileName,
      );
      if (!mounted) return;
      final progress = (asJsonMap(result)['progreso_porcentaje'] as num?)
          ?.toInt();
      EnrollmentRecord? updated;
      for (final item in courses.enrollments) {
        if (item.id == _enrollment.id) {
          updated = item;
          break;
        }
      }
      setState(() {
        if (updated != null) {
          _enrollment = updated;
        } else if (progress != null) {
          _enrollment = EnrollmentRecord(
            raw: {..._enrollment.raw, 'progreso_porcentaje': progress},
          );
        }
      });
      final strings = AppLocalizations.of(context);
      if (!wasEligible && _isCertificateEligible()) {
        await showCelebrationDialog(
          context,
          title: strings.text('courseCompletedTitle'),
          message: strings.text('courseCompletionMessage').replaceAll(
            '{course}',
            _enrollment.title,
          ),
        );
        if (!mounted) return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${strings.text('activitySubmitted')} '
            '${strings.text('progress')}: ${_enrollment.progress}%',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(readableError(error))));
    }
  }

  Future<void> _issueCertificate() async {
    final enrollment = _enrollment;
    final offer = _offer!;
    final repository = context.read<EducationRepository>();
    final user = context.read<AuthProvider>().user ?? <String, dynamic>{};
    setState(() => _issuing = true);
    try {
      final issued = await repository.issueCertificate(enrollment.id);
      if (!mounted) return;
      final number = issued['numero_certificado'] as String?;
      JsonMap? fullRecord;
      String? detailsError;
      try {
        final certificates = await repository.getMyCertificates();
        if (!mounted) return;
        for (final item in certificates) {
          if (item['numero_certificado'] == number) {
            fullRecord = item;
            break;
          }
        }
      } catch (error) {
        if (!mounted) return;
        detailsError = readableError(error);
      }
      if (!mounted) return;
      final certificate =
          fullRecord ??
          {
            ...issued,
            'inscripcion': {
              ...enrollment.raw,
              'estudiante': {'usuario': user},
              'oferta': {...enrollment.offer, 'curso': offer.course},
            },
          };
      final strings = AppLocalizations.of(context);
      await showCelebrationDialog(
        context,
        title: strings.text('certificateIssuedCelebration'),
        message: strings.text('certificateIssuedMessage').replaceAll(
          '{course}',
          enrollment.title,
        ),
        detail: number,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CertificateDetailScreen(certificate: certificate),
        ),
      );
      if (!mounted) return;
      if (detailsError != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(detailsError)));
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(readableError(error))));
    } finally {
      if (mounted) setState(() => _issuing = false);
    }
  }

  Future<void> _openResource(String source) async {
    final parsed = Uri.tryParse(source);
    final uri = parsed == null
        ? null
        : parsed.hasScheme
        ? parsed
        : Uri.parse(ApiConfig.baseUrl).resolve(source);
    if (uri == null || !['http', 'https'].contains(uri.scheme)) {
      _showResourceError();
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (!opened) _showResourceError();
  }

  void _showResourceError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).text('couldNotOpenResource'),
        ),
      ),
    );
  }

  Map<int, JsonMap> _deliveriesByActivity() {
    final deliveries = asJsonList(_enrollment.raw['entregas']);
    final result = <int, JsonMap>{};
    for (final delivery in deliveries) {
      final activityId = (delivery['actividad_id'] as num?)?.toInt();
      if (activityId != null) result.putIfAbsent(activityId, () => delivery);
    }
    return result;
  }

  bool _isCertificateEligible() {
    if (_offer == null) return false;
    final deliveries = _deliveriesByActivity();
    final activities = [
      for (final module in _offer!.modules)
        ...asJsonList(module['actividades']),
    ];
    return activities.isNotEmpty &&
        activities.every(
          (activity) => _isComplete(
            deliveries[(activity['id'] as num?)?.toInt()],
            activity['puntaje_maximo'] as num?,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.text('courseProgressTitle'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: _buildContent(context, strings),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, AppLocalizations strings) {
    if (_loading) return const LoadingView();
    if (_error != null || _offer == null) {
      return ErrorView(message: _error ?? strings.text('noData'));
    }

    final modules = List<JsonMap>.of(_offer!.modules)
      ..sort(
        (left, right) =>
            _order(left['orden']).compareTo(_order(right['orden'])),
      );
    final deliveries = _deliveriesByActivity();
    final activities = <ActivityRecord>[];
    for (final module in modules) {
      final moduleActivities =
          List<JsonMap>.of(asJsonList(module['actividades']))..sort(
            (left, right) =>
                _order(left['orden']).compareTo(_order(right['orden'])),
          );
      activities.addAll(
        moduleActivities.map((activity) => ActivityRecord(raw: activity)),
      );
    }
    final completedCount = activities
        .where(
          (activity) => _isComplete(
            deliveries[activity.id],
            activity.raw['puntaje_maximo'] as num?,
          ),
        )
        .length;
    final certificateEligible =
        activities.isNotEmpty && completedCount == activities.length;
    ActivityRecord? nextActivity;
    for (final activity in activities) {
      if (!_isComplete(
        deliveries[activity.id],
        activity.raw['puntaje_maximo'] as num?,
      )) {
        nextActivity = activity;
        break;
      }
    }
    final coachSuggestions = <String>[
      if (certificateEligible) strings.text('coachAllDone'),
      if (!certificateEligible && nextActivity != null)
        strings.text('coachNextActivity').replaceAll(
          '{activity}',
          nextActivity.title,
        ),
      if (!certificateEligible)
        strings.text('coachProgress').replaceAll(
          '{progress}',
          '${_enrollment.progress}',
        ),
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildHero(context, strings, completedCount, activities.length),
        const SizedBox(height: 12),
        EduCoachPanel(suggestions: coachSuggestions),
        if (certificateEligible) ...[
          const SizedBox(height: 16),
          _buildCertificateBanner(context, strings),
        ],
        const SizedBox(height: 24),
        Text(
          strings.text('activities'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        for (final module in modules)
          _ModuleSection(
            module: module,
            deliveries: deliveries,
            onSubmit: _submit,
            onOpenResource: _openResource,
          ),
      ],
    );
  }

  Widget _buildHero(
    BuildContext context,
    AppLocalizations strings,
    int completedCount,
    int totalCount,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final progress = (_enrollment.progress.clamp(0, 100)) / 100;
    final grade = _enrollment.raw['calificacion_final'];
    final status = switch (_enrollment.state) {
      'Completado' => strings.text('stateCompleted'),
      'Activo' => strings.text('stateActive'),
      'Pendiente' => strings.text('statePending'),
      'Abandonado' => strings.text('stateAbandoned'),
      'Suspendido' => strings.text('stateSuspended'),
      _ => _enrollment.state,
    };

    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.primaryContainer,
              colorScheme.surfaceContainerHighest,
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final progressIndicator = TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progress),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) => SizedBox(
                  width: 104,
                  height: 104,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: value,
                          strokeWidth: 9,
                          backgroundColor: colorScheme.onSurface.withValues(
                            alpha: 0.12,
                          ),
                        ),
                      ),
                      Text(
                        '${(value * 100).round()}%',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              );
              final summary = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _enrollment.title,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${strings.text('progress')}: ${_enrollment.progress}%',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SummaryChip(
                        icon: Icons.task_alt_outlined,
                        label:
                            '$completedCount/$totalCount '
                            '${strings.text('activitiesCompleted')}',
                      ),
                      _SummaryChip(
                        icon: Icons.school_outlined,
                        label: '${strings.text('enrollmentStatus')}: $status',
                      ),
                      if (grade != null && '$grade'.isNotEmpty)
                        _SummaryChip(
                          icon: Icons.stars_outlined,
                          label: '${strings.text('finalGrade')}: $grade',
                        ),
                    ],
                  ),
                ],
              );

              if (constraints.maxWidth < 520) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.center,
                      child: progressIndicator,
                    ),
                    const SizedBox(height: 20),
                    summary,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  progressIndicator,
                  const SizedBox(width: 24),
                  Expanded(child: summary),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCertificateBanner(
    BuildContext context,
    AppLocalizations strings,
  ) {
    final colors = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.94, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Card(
        elevation: 4,
        shadowColor: colors.tertiary.withValues(alpha: 0.45),
        color: colors.tertiaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.verified_outlined,
                    color: colors.onTertiaryContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      strings.text('courseCompletedTitle'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: colors.onTertiaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                strings.text('courseCompletionMessage').replaceAll(
                  '{course}',
                  _enrollment.title,
                ),
                style: TextStyle(color: colors.onTertiaryContainer),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _issuing ? null : _issueCertificate,
                icon: _issuing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.workspace_premium_outlined),
                label: Text(strings.text('certificateAction')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModuleSection extends StatelessWidget {
  const _ModuleSection({
    required this.module,
    required this.deliveries,
    required this.onSubmit,
    required this.onOpenResource,
  });

  final JsonMap module;
  final Map<int, JsonMap> deliveries;
  final Future<void> Function(
    int activityId,
    String response,
    Uint8List? fileBytes,
    String? fileName,
  )
  onSubmit;
  final Future<void> Function(String source) onOpenResource;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final rawActivities = List<JsonMap>.of(asJsonList(module['actividades']))
      ..sort(
        (left, right) =>
            _order(left['orden']).compareTo(_order(right['orden'])),
      );
    final activities = rawActivities
        .map((activity) => ActivityRecord(raw: activity))
        .toList();
    final completed = activities
        .where(
          (activity) => _isComplete(
            deliveries[activity.id],
            activity.raw['puntaje_maximo'] as num?,
          ),
        )
        .length;
    final duration = (module['duracion_estimada_minutos'] as num?)?.toInt();

    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        leading: const CircleAvatar(child: Icon(Icons.menu_book_outlined)),
        title: Text(
          module['titulo'] as String? ?? strings.text('activities'),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${strings.text('moduleProgress')}: '
                '$completed/${activities.length}'
                '${duration != null && duration > 0 ? ' · $duration ${strings.text('minutesShort')}' : ''}',
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: activities.isEmpty ? 0 : completed / activities.length,
                  minHeight: 5,
                ),
              ),
            ],
          ),
        ),
        children: [
          for (final activity in activities)
            ActivitySubmissionTile(
              key: ValueKey(activity.id),
              activity: activity,
              delivery: deliveries[activity.id],
              onSubmit: (response, bytes, fileName) =>
                  onSubmit(activity.id, response, bytes, fileName),
              onOpenResource: onOpenResource,
            ),
        ],
      ),
    );
  }
}

class ActivitySubmissionTile extends StatefulWidget {
  const ActivitySubmissionTile({
    required this.activity,
    required this.delivery,
    required this.onSubmit,
    required this.onOpenResource,
    super.key,
  });

  final ActivityRecord activity;
  final JsonMap? delivery;
  final Future<void> Function(
    String response,
    Uint8List? fileBytes,
    String? fileName,
  )
  onSubmit;
  final Future<void> Function(String source) onOpenResource;

  @override
  State<ActivitySubmissionTile> createState() => _ActivitySubmissionTileState();
}

class _ActivitySubmissionTileState extends State<ActivitySubmissionTile> {
  static const _allowedExtensions = [
    'py',
    'js',
    'ts',
    'jsx',
    'tsx',
    'sql',
    'dart',
    'java',
    'c',
    'cpp',
    'cs',
    'php',
    'html',
    'css',
    'json',
    'xml',
    'yaml',
    'yml',
    'md',
    'txt',
    'pdf',
    'zip',
  ];

  late final TextEditingController _response;
  PlatformFile? _selectedFile;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _response = TextEditingController();
  }

  @override
  void dispose() {
    _response.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.onSubmit(
        _response.text.trim(),
        _selectedFile?.bytes,
        _selectedFile?.name,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions,
        withData: true,
      );
      if (!mounted || result == null) return;
      final file = result.files.single;
      final strings = AppLocalizations.of(context);
      if (file.size > 10 * 1024 * 1024) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.text('fileTooLarge'))));
        return;
      }
      if (file.bytes == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.text('fileReadError'))));
        return;
      }
      setState(() => _selectedFile = file);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${AppLocalizations.of(context).text('filePickerError')} $error',
          ),
        ),
      );
    }
  }

  Future<void> _playResource(JsonMap resource) async {
    final source = resource['url'] as String?;
    if (source == null || source.isEmpty) return;
    final videoId = _youtubeVideoId(source);
    if (videoId == null) {
      await widget.onOpenResource(source);
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) => _YoutubeVideoDialog(
        videoId: videoId,
        title: resource['titulo'] as String? ?? '',
        description: resource['descripcion'] as String? ?? '',
        url: source,
        languageCode: Localizations.localeOf(context).languageCode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final completed = _isComplete(
      widget.delivery,
      widget.activity.raw['puntaje_maximo'] as num?,
    );
    final hasDelivery = _hasDelivery(widget.delivery);
    final resources = widget.activity.resources;
    final maximumScore = widget.activity.raw['puntaje_maximo'];
    final duration = (widget.activity.raw['tiempo_estimado_minutos'] as num?)
        ?.toInt();

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: Icon(_activityIcon(widget.activity.type)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.activity.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (widget.activity.description?.isNotEmpty == true)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            widget.activity.description!,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusBadge(completed: completed),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (maximumScore != null)
                  _MetadataChip(
                    icon: Icons.stars_outlined,
                    label: '$maximumScore ${strings.text('pointsShort')}',
                  ),
                if (duration != null && duration > 0)
                  _MetadataChip(
                    icon: Icons.schedule_outlined,
                    label: '$duration ${strings.text('minutesShort')}',
                  ),
                if (widget.activity.raw['obligatoria'] == true)
                  _MetadataChip(
                    icon: Icons.flag_outlined,
                    label: strings.text('required'),
                  ),
              ],
            ),
            if (resources.isNotEmpty) ...[
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final resource in resources)
                    _buildResource(resource, strings),
                ],
              ),
            ],
            const SizedBox(height: 14),
            if (hasDelivery)
              _buildDeliveryDetails(context, strings, widget.delivery!)
            else
              _buildSubmissionForm(context, strings),
          ],
        ),
      ),
    );
  }

  Widget _buildResource(JsonMap resource, AppLocalizations strings) {
    final source = resource['url'] as String? ?? '';
    final title = resource['titulo'] as String? ?? strings.text('resources');
    final videoId = _youtubeVideoId(source);
    if (videoId != null) {
      return _YoutubeResourceCard(
        videoId: videoId,
        title: title,
        description: resource['descripcion'] as String? ?? '',
        onTap: () => _playResource(resource),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: ActionChip(
        avatar: Icon(_resourceIcon(resource['tipo']), size: 18),
        label: Text(title),
        onPressed: source.isEmpty ? null : () => _playResource(resource),
      ),
    );
  }

  Widget _buildDeliveryDetails(
    BuildContext context,
    AppLocalizations strings,
    JsonMap delivery,
  ) {
    final colors = Theme.of(context).colorScheme;
    final response = delivery['respuesta_texto'] as String?;
    final feedback = delivery['retroalimentacion'] as String?;
    final score = delivery['puntaje_obtenido'];
    final fileUrl = delivery['archivo_url'] as String?;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (response != null && response.trim().isNotEmpty) ...[
            Text(
              strings.text('submittedAnswer'),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            SelectableText(response),
          ],
          if (score != null) ...[
            if (response != null && response.trim().isNotEmpty)
              const SizedBox(height: 10),
            Text(
              '${strings.text('earnedScore')}: $score',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ],
          if (feedback != null && feedback.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              strings.text('instructorFeedback'),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Text(feedback),
          ],
          if (fileUrl != null && fileUrl.isNotEmpty) ...[
            const SizedBox(height: 8),
            ActionChip(
              avatar: const Icon(Icons.attach_file, size: 18),
              label: Text(_fileNameFromUrl(fileUrl, strings)),
              onPressed: () => widget.onOpenResource(fileUrl),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSubmissionForm(
    BuildContext context,
    AppLocalizations strings,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _response,
        minLines: 3,
        maxLines: 6,
        enabled: !_submitting,
        decoration: InputDecoration(
          labelText: strings.text('response'),
          filled: true,
          alignLabelWithHint: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _submitting ? null : _pickFile,
        icon: const Icon(Icons.attach_file),
        label: Text(strings.text('attachCodeFile')),
      ),
      if (_selectedFile != null) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.description_outlined),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_selectedFile!.name} · ${_formatFileSize(_selectedFile!.size)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: strings.text('removeFile'),
                onPressed: _submitting
                    ? null
                    : () => setState(() => _selectedFile = null),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: _submitting ? null : _submit,
        icon: _submitting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.upload_file_outlined),
        label: Text(strings.text('submit')),
      ),
    ],
  );
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 18),
    label: Text(label),
    visualDensity: VisualDensity.compact,
  );
}

class _MetadataChip extends StatelessWidget {
  const _MetadataChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 16),
    label: Text(label),
    visualDensity: VisualDensity.compact,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.completed});

  final bool completed;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final color = completed
        ? colors.tertiaryContainer
        : colors.surfaceContainerHighest;
    final foreground = completed
        ? colors.onTertiaryContainer
        : colors.onSurfaceVariant;
    return Chip(
      avatar: Icon(
        completed ? Icons.check_circle_outline : Icons.hourglass_empty,
        size: 16,
        color: foreground,
      ),
      label: Text(
        strings.text(completed ? 'statusCompleted' : 'statusPending'),
        style: TextStyle(color: foreground),
      ),
      backgroundColor: color,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _YoutubeResourceCard extends StatelessWidget {
  const _YoutubeResourceCard({
    required this.videoId,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final String videoId;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: AppLocalizations.of(context).text('playVideo'),
      child: Card(
        elevation: 0.5,
        margin: const EdgeInsets.only(bottom: 8),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 124,
                    height: 76,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          'https://img.youtube.com/vi/$videoId/hqdefault.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              ColoredBox(
                                color: colors.surfaceContainerHighest,
                                child: Icon(
                                  Icons.ondemand_video_outlined,
                                  color: colors.onSurfaceVariant,
                                  size: 32,
                                ),
                              ),
                        ),
                        ColoredBox(
                          color: Colors.black.withValues(alpha: 0.24),
                          child: const Icon(
                            Icons.play_circle_fill_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.play_arrow_rounded, color: colors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _YoutubeVideoDialog extends StatefulWidget {
  const _YoutubeVideoDialog({
    required this.videoId,
    required this.title,
    required this.description,
    required this.url,
    required this.languageCode,
  });

  final String videoId;
  final String title;
  final String description;
  final String url;
  final String languageCode;

  @override
  State<_YoutubeVideoDialog> createState() => _YoutubeVideoDialogState();
}

class _YoutubeVideoDialogState extends State<_YoutubeVideoDialog> {
  late final YoutubePlayerController _controller =
      YoutubePlayerController.fromVideoId(
        videoId: widget.videoId,
        autoPlay: false,
        params: YoutubePlayerParams(
          showFullscreenButton: true,
          captionLanguage: widget.languageCode,
          interfaceLanguage: widget.languageCode,
        ),
      );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  Future<void> _openOnYouTube() async {
    final opened = await launchUrl(
      Uri.parse(widget.url),
      mode: LaunchMode.externalApplication,
    );
    if (!mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).text('couldNotOpenResource'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.play_circle_outline, color: colors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: strings.text('cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                if (widget.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(widget.description),
                ],
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final aspectRatio = (constraints.maxWidth / 200)
                        .clamp(1.0, 16 / 9)
                        .toDouble();
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: YoutubePlayer(
                        controller: _controller,
                        aspectRatio: aspectRatio,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _openOnYouTube,
                      icon: const Icon(Icons.open_in_new),
                      label: Text(strings.text('openOnYouTube')),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(strings.text('cancel')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

bool _isComplete(JsonMap? delivery, num? maximumScore) {
  final rawScore = delivery?['puntaje_obtenido'];
  final score = rawScore is num
      ? rawScore
      : num.tryParse(rawScore?.toString() ?? '');
  return delivery?['estado'] == 'Calificado' &&
      score != null &&
      maximumScore != null &&
      score >= maximumScore * 0.6;
}

bool _hasDelivery(JsonMap? delivery) {
  final state = delivery?['estado'];
  return state == 'Entregado' || state == 'Calificado';
}

String? _youtubeVideoId(String source) {
  final uri = Uri.tryParse(source.trim());
  if (uri == null) return null;

  final host = uri.host.toLowerCase();
  String? videoId;
  if (host == 'youtu.be' || host == 'www.youtu.be') {
    videoId = uri.pathSegments.isEmpty ? null : uri.pathSegments.first;
  } else if (host == 'youtube.com' ||
      host.endsWith('.youtube.com') ||
      host == 'youtube-nocookie.com' ||
      host.endsWith('.youtube-nocookie.com')) {
    if (uri.path == '/watch') {
      videoId = uri.queryParameters['v'];
    } else if (uri.pathSegments.length >= 2 &&
        ['embed', 'shorts', 'live'].contains(uri.pathSegments.first)) {
      videoId = uri.pathSegments[1];
    }
  }
  if (videoId == null || !RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(videoId)) {
    return null;
  }
  return videoId;
}

int _order(dynamic value) => (value as num?)?.toInt() ?? 0;

IconData _activityIcon(dynamic type) {
  final normalized = (type as String? ?? '').toLowerCase();
  if (normalized.contains('cuestionario')) return Icons.quiz_outlined;
  if (normalized.contains('tarea') || normalized.contains('proyecto')) {
    return Icons.assignment_outlined;
  }
  if (normalized.contains('foro')) return Icons.forum_outlined;
  if (normalized.contains('examen')) return Icons.edit_note_outlined;
  if (normalized.contains('video') || normalized.contains('lectura')) {
    return Icons.play_circle_outline;
  }
  return Icons.menu_book_outlined;
}

IconData _resourceIcon(dynamic type) {
  final normalized = (type as String? ?? '').toLowerCase();
  if (normalized.contains('video') || normalized.contains('audio')) {
    return Icons.play_circle_outline;
  }
  if (normalized.contains('documento') || normalized.contains('pdf')) {
    return Icons.picture_as_pdf_outlined;
  }
  if (normalized.contains('imagen')) return Icons.image_outlined;
  return Icons.link_outlined;
}

String _fileNameFromUrl(String source, AppLocalizations strings) {
  final uri = Uri.tryParse(source);
  if (uri == null || uri.pathSegments.isEmpty) {
    return strings.text('downloadFile');
  }
  final storedName = Uri.decodeComponent(uri.pathSegments.last);
  final name = storedName.replaceFirst(
    RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}-'),
    '',
  );
  return name.isEmpty ? strings.text('downloadFile') : name;
}

String _formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
