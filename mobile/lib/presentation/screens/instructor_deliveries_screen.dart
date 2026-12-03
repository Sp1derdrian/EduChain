import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_config.dart';
import '../../core/localization/app_localizations.dart';
import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';
import '../widgets/async_state.dart';

class InstructorDeliveriesScreen extends StatefulWidget {
  const InstructorDeliveriesScreen({super.key});

  @override
  State<InstructorDeliveriesScreen> createState() =>
      _InstructorDeliveriesScreenState();
}

class _InstructorDeliveriesScreenState
    extends State<InstructorDeliveriesScreen> {
  List<JsonMap> _deliveries = [];
  bool _loading = true;
  String? _error;
  String _filter = 'all';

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
      final deliveries = await context
          .read<EducationRepository>()
          .getInstructorDeliveries();
      if (!mounted) return;
      setState(() => _deliveries = deliveries);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = readableError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<JsonMap> get _visibleDeliveries => _deliveries.where((delivery) {
    if (_filter == 'pending') return delivery['estado'] != 'Calificado';
    if (_filter == 'graded') return delivery['estado'] == 'Calificado';
    return true;
  }).toList();

  Future<void> _grade(JsonMap delivery) async {
    final strings = AppLocalizations.of(context);
    final activity = asJsonMap(delivery['actividad']);
    final maxScore = (activity['puntaje_maximo'] as num?)?.toDouble() ?? 0;
    final grade = await showDialog<JsonMap>(
      context: context,
      builder: (_) => _GradeDeliveryDialog(
        strings: strings,
        maxScore: maxScore,
        isEditing: delivery['estado'] == 'Calificado',
        initialScore: delivery['puntaje_obtenido']?.toString(),
        initialFeedback: delivery['retroalimentacion'] as String?,
      ),
    );
    if (grade == null || !mounted) return;

    try {
      await context.read<EducationRepository>().gradeDelivery(
        (delivery['id'] as num).toInt(),
        score: grade['score'] as num,
        feedback: grade['feedback'] as String,
      );
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.text('gradeSaved'))));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(readableError(error))));
    }
  }

  Future<void> _openAttachment(String source) async {
    final strings = AppLocalizations.of(context);
    final parsed = Uri.tryParse(source);
    final uri = parsed == null
        ? null
        : parsed.hasScheme
        ? parsed
        : Uri.parse(ApiConfig.baseUrl).resolve(source);
    if (uri == null || !['http', 'https'].contains(uri.scheme)) {
      _showFileError(strings);
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (!opened) _showFileError(strings);
    } catch (error) {
      if (!mounted) return;
      _showFileError(strings);
    }
  }

  void _showFileError(AppLocalizations strings) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(strings.text('fileOpenError'))));
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse('$value')?.toLocal();
    if (date == null) return '$value';
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final filtered = _visibleDeliveries;
    if (_loading && _deliveries.isEmpty) return const LoadingView();
    if (_error != null && _deliveries.isEmpty) {
      return ErrorView(message: _error!, onRetry: _load);
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                strings.text('instructorDeliveries'),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'all',
                    label: Text(strings.text('allDeliveries')),
                  ),
                  ButtonSegment(
                    value: 'pending',
                    label: Text(strings.text('pendingDeliveries')),
                  ),
                  ButtonSegment(
                    value: 'graded',
                    label: Text(strings.text('gradedDeliveries')),
                  ),
                ],
                selected: {_filter},
                onSelectionChanged: (selection) =>
                    setState(() => _filter = selection.first),
              ),
              if (_loading) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                MaterialBanner(
                  content: Text(_error!),
                  actions: [
                    TextButton(
                      onPressed: _load,
                      child: Text(strings.text('retry')),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: Text(strings.text('noDeliveries'))),
                )
              else
                for (final delivery in filtered)
                  _deliveryCard(context, strings, delivery),
            ],
          ),
        ),
      ),
    );
  }

  Widget _deliveryCard(
    BuildContext context,
    AppLocalizations strings,
    JsonMap delivery,
  ) {
    final student = asJsonMap(delivery['estudiante']);
    final course = asJsonMap(delivery['curso']);
    final module = asJsonMap(delivery['modulo']);
    final activity = asJsonMap(delivery['actividad']);
    final isGraded = delivery['estado'] == 'Calificado';
    final response = delivery['respuesta_texto'] as String?;
    final fileUrl = delivery['archivo_url'] as String?;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                CircleAvatar(
                  backgroundColor: colorScheme.primaryContainer,
                  child: Icon(Icons.person_outline, color: colorScheme.primary),
                ),
                SizedBox(
                  width: 250,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${student['nombre'] ?? ''} ${student['apellido'] ?? ''}'
                            .trim(),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${student['email'] ?? ''}'
                        '${student['matricula'] == null || student['matricula'] == '' ? '' : ' · ${student['matricula']}'}',
                      ),
                    ],
                  ),
                ),
                Chip(
                  avatar: Icon(
                    isGraded ? Icons.check_circle : Icons.schedule,
                    size: 18,
                  ),
                  label: Text(
                    strings.text(
                      isGraded ? 'gradedDeliveries' : 'pendingDeliveries',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              course['titulo'] as String? ?? '',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${strings.text('module')}: ${module['titulo'] ?? ''} · '
              '${strings.text('activity')}: ${activity['titulo'] ?? ''}',
            ),
            const SizedBox(height: 4),
            Text(
              '${strings.text('submittedAt')}: '
              '${_formatDate(delivery['fecha_entrega'])}',
            ),
            if (response != null && response.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(strings.text('response')),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SelectableText(response),
              ),
            ],
            if (fileUrl != null && fileUrl.isNotEmpty) ...[
              const SizedBox(height: 12),
              ActionChip(
                avatar: const Icon(Icons.attach_file),
                label: Text(strings.text('downloadFile')),
                onPressed: () => _openAttachment(fileUrl),
              ),
            ],
            if (isGraded) ...[
              const SizedBox(height: 12),
              Text(
                '${strings.text('score')}: '
                '${delivery['puntaje_obtenido'] ?? 0}/'
                '${activity['puntaje_maximo'] ?? 0}',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              if (delivery['retroalimentacion'] is String &&
                  (delivery['retroalimentacion'] as String).isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '${strings.text('feedback')}: '
                  '${delivery['retroalimentacion']}',
                ),
              ],
            ],
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.icon(
                onPressed: () => _grade(delivery),
                icon: const Icon(Icons.edit_note),
                label: Text(
                  strings.text(isGraded ? 'editGrade' : 'gradeDelivery'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GradeDeliveryDialog extends StatefulWidget {
  const _GradeDeliveryDialog({
    required this.strings,
    required this.maxScore,
    required this.isEditing,
    this.initialScore,
    this.initialFeedback,
  });

  final AppLocalizations strings;
  final double maxScore;
  final bool isEditing;
  final String? initialScore;
  final String? initialFeedback;

  @override
  State<_GradeDeliveryDialog> createState() => _GradeDeliveryDialogState();
}

class _GradeDeliveryDialogState extends State<_GradeDeliveryDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _scoreController;
  late final TextEditingController _feedbackController;

  @override
  void initState() {
    super.initState();
    _scoreController = TextEditingController(text: widget.initialScore ?? '');
    _feedbackController = TextEditingController(
      text: widget.initialFeedback ?? '',
    );
  }

  @override
  void dispose() {
    _scoreController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  String _formatNumber(num value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      scrollable: true,
      title: Text(
        strings.text(widget.isEditing ? 'editGrade' : 'gradeDelivery'),
      ),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _scoreController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: InputDecoration(
                  labelText: strings.text('score'),
                  helperText:
                      '${strings.text('maximumScore')}: '
                      '${_formatNumber(widget.maxScore)}',
                ),
                validator: (value) {
                  final score = double.tryParse(value?.trim() ?? '');
                  if (score == null || score < 0 || score > widget.maxScore) {
                    return strings
                        .text('scoreRangeError')
                        .replaceAll('{max}', _formatNumber(widget.maxScore));
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _feedbackController,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(
                  labelText: strings.text('feedback'),
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.text('cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop({
              'score': double.parse(_scoreController.text.trim()),
              'feedback': _feedbackController.text.trim(),
            });
          },
          child: Text(strings.text('save')),
        ),
      ],
    );
  }
}
