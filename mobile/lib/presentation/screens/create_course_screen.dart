import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';
import '../widgets/async_state.dart';

class CreateCourseScreen extends StatefulWidget {
  const CreateCourseScreen({this.courseId, super.key});

  final int? courseId;

  @override
  State<CreateCourseScreen> createState() => _CreateCourseScreenState();
}

class _CreateCourseScreenState extends State<CreateCourseScreen> {
  static const _levelLabels = {
    'Básico': 'levelBasic',
    'Intermedio': 'levelIntermediate',
    'Avanzado': 'levelAdvanced',
  };
  static const _activityTypeLabels = {
    'Tarea': 'activityTypeTask',
    'Proyecto': 'activityTypeProject',
    'Cuestionario': 'activityTypeQuiz',
    'Foro': 'activityTypeForum',
    'Examen': 'activityTypeExam',
  };

  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _objectivesController = TextEditingController();
  final _durationController = TextEditingController(text: '12');
  final _creditsController = TextEditingController(text: '3');
  final _currencyController = TextEditingController(text: 'USD');
  final _priceController = TextEditingController(text: '149.00');
  final _originalPriceController = TextEditingController(text: '199.00');
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();
  final _capacityController = TextEditingController(text: '100');
  final List<_CourseModuleDraft> _modules = [];

  List<JsonMap> _countries = [];
  List<JsonMap> _languages = [];
  List<JsonMap> _institutions = [];
  int? _countryId;
  int? _courseLanguageId;
  int? _offerLanguageId;
  int? _institutionId;
  String _level = 'Intermedio';
  bool _loadingReferences = true;
  bool _loadingCourse = false;
  bool _publishing = false;
  String? _referenceError;
  String? _courseError;
  bool _offerActive = true;

  @override
  void initState() {
    super.initState();
    _modules.add(_newModule());
    _loadReferenceData();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _objectivesController.dispose();
    _durationController.dispose();
    _creditsController.dispose();
    _currencyController.dispose();
    _priceController.dispose();
    _originalPriceController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _capacityController.dispose();
    for (final module in _modules) {
      module.dispose();
    }
    super.dispose();
  }

  _CourseModuleDraft _newModule({
    int? id,
    String title = '',
    String description = '',
    String duration = '90',
  }) {
    return _CourseModuleDraft(
      id: id,
      title: title,
      description: description,
      duration: duration,
    )..activities.add(_newActivity());
  }

  _CourseActivityDraft _newActivity({
    int? id,
    String title = '',
    String description = '',
    String youtubeUrl = '',
    int? youtubeResourceId,
    List<JsonMap> resources = const [],
    String type = 'Tarea',
    String maxScore = '100',
    String estimatedMinutes = '45',
  }) {
    return _CourseActivityDraft(
      id: id,
      title: title,
      description: description,
      youtubeUrl: youtubeUrl,
      youtubeResourceId: youtubeResourceId,
      resources: resources,
      type: type,
      maxScore: maxScore,
      estimatedMinutes: estimatedMinutes,
    );
  }

  Future<void> _loadReferenceData() async {
    final repository = context.read<EducationRepository>();
    if (_referenceError != null) setState(() => _referenceError = null);
    try {
      final results = await Future.wait([
        repository.getCountries(),
        repository.getLanguages(),
        repository.getInstitutions(),
      ]);
      if (!mounted) return;
      setState(() {
        _countries = results[0];
        _languages = results[1];
        _institutions = results[2];
        _countryId = _countries.isEmpty
            ? null
            : (_countries.first['id'] as num).toInt();
        _courseLanguageId = _defaultSpanishLanguageId();
        _offerLanguageId = _courseLanguageId;
        _institutionId = _institutions.isEmpty
            ? null
            : (_institutions.first['id'] as num).toInt();
        _countryId = _institutionCountryId() ?? _countryId;
        _loadingReferences = false;
      });
      if (widget.courseId != null) await _loadCourseEditor();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _referenceError = readableError(error);
        _loadingReferences = false;
      });
    }
  }

  Future<void> _loadCourseEditor() async {
    final courseId = widget.courseId;
    if (courseId == null) return;
    setState(() {
      _loadingCourse = true;
      _courseError = null;
    });
    try {
      final data = await context.read<EducationRepository>().getCourseEditor(
        courseId,
      );
      if (!mounted) return;
      final course = asJsonMap(data['curso']);
      final offer = asJsonMap(data['oferta']);
      final moduleValues = asJsonList(course['modulos']);
      setState(() {
        _codeController.text = course['codigo_interno'] as String? ?? '';
        _titleController.text = course['titulo'] as String? ?? '';
        _descriptionController.text =
            course['descripcion_general'] as String? ?? '';
        _objectivesController.text = course['objetivos'] as String? ?? '';
        _durationController.text = '${course['duracion_horas'] ?? ''}';
        _creditsController.text = '${course['creditos'] ?? ''}';
        _level = _levelLabels.containsKey(course['nivel'])
            ? course['nivel'] as String
            : 'Intermedio';
        _courseLanguageId = (course['idioma_imparticion_id'] as num?)?.toInt();
        _institutionId = (course['institucion_id'] as num?)?.toInt();
        _countryId = (offer['pais_id'] as num?)?.toInt();
        _offerLanguageId = (offer['idioma_oferta_id'] as num?)?.toInt();
        _currencyController.text = offer['moneda_precio'] as String? ?? 'USD';
        _priceController.text = '${offer['precio'] ?? ''}';
        _originalPriceController.text = '${offer['precio_original'] ?? ''}';
        _startDateController.text = _dateText(offer['fecha_inicio']);
        _endDateController.text = _dateText(offer['fecha_fin']);
        _capacityController.text = '${offer['capacidad_maxima'] ?? ''}';
        _offerActive = offer['activa'] as bool? ?? true;

        for (final module in _modules) {
          module.dispose();
        }
        _modules.clear();
        for (final moduleValue in moduleValues) {
          final module = _CourseModuleDraft(
            id: (moduleValue['id'] as num?)?.toInt(),
            title: moduleValue['titulo'] as String? ?? '',
            description: moduleValue['descripcion'] as String? ?? '',
            duration: '${moduleValue['duracion_estimada_minutos'] ?? ''}',
          );
          for (final activityValue in asJsonList(moduleValue['actividades'])) {
            final resources = asJsonList(activityValue['recursos'])
                .map(Map<String, dynamic>.from)
                .toList();
            final youtubeResource = resources.cast<JsonMap?>().firstWhere(
              (resource) =>
                  resource != null &&
                  (resource['formato'] as String? ?? '').toLowerCase() ==
                      'youtube',
              orElse: () => null,
            );
            module.activities.add(
              _CourseActivityDraft(
                id: (activityValue['id'] as num?)?.toInt(),
                title: activityValue['titulo'] as String? ?? '',
                description: activityValue['descripcion'] as String? ?? '',
                youtubeUrl: youtubeResource?['url'] as String? ?? '',
                youtubeResourceId: (youtubeResource?['id'] as num?)?.toInt(),
                resources: resources,
                type: activityValue['tipo'] as String? ?? 'Tarea',
                maxScore: '${activityValue['puntaje_maximo'] ?? 100}',
                estimatedMinutes:
                    '${activityValue['tiempo_estimado_minutos'] ?? ''}',
              ),
            );
          }
          if (module.activities.isEmpty) {
            module.activities.add(_newActivity());
          }
          _modules.add(module);
        }
        if (_modules.isEmpty) _modules.add(_newModule());
        _loadingCourse = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _courseError = readableError(error);
        _loadingCourse = false;
      });
    }
  }

  String _dateText(dynamic value) {
    if (value is DateTime) return value.toIso8601String().substring(0, 10);
    final text = '$value';
    if (text == 'null') return '';
    return text.length > 10 ? text.substring(0, 10) : text;
  }

  int? _defaultSpanishLanguageId() {
    for (final language in _languages) {
      if ((language['codigo_iso'] as String? ?? '').toLowerCase() == 'es') {
        return (language['id'] as num).toInt();
      }
    }
    return _languages.isEmpty ? null : (_languages.first['id'] as num).toInt();
  }

  int? _institutionCountryId() {
    for (final institution in _institutions) {
      if ((institution['id'] as num?)?.toInt() == _institutionId) {
        return (institution['pais_id'] as num?)?.toInt();
      }
    }
    return null;
  }

  void _selectInstitution(int? value) {
    setState(() {
      _institutionId = value;
      final countryId = _institutionCountryId();
      if (countryId != null &&
          _countries.any(
            (country) => (country['id'] as num).toInt() == countryId,
          )) {
        _countryId = countryId;
      }
    });
  }

  void _loadTemplate() {
    final timestamp = DateTime.now().millisecondsSinceEpoch
        .toRadixString(36)
        .toUpperCase();
    _codeController.text = 'MICRO-DEMO-$timestamp';
    _titleController.text = 'Desarrollo de Microservicios con Node.js y Docker';
    _descriptionController.text =
        'Diseña y construye servicios independientes con Node.js, contenedores '
        'Docker y comunicación HTTP. El curso termina con una arquitectura '
        'ejecutable y documentada.';
    _objectivesController.text =
        'Crear una API modular, empaquetarla en contenedores, definir su '
        'configuración y documentar cómo ejecutar y probar cada servicio.';
    _durationController.text = '16';
    _creditsController.text = '4';
    _currencyController.text = 'USD';
    _priceController.text = '149.00';
    _originalPriceController.text = '199.00';
    _capacityController.text = '100';
    _level = 'Intermedio';

    for (final module in _modules) {
      module.dispose();
    }
    _modules
      ..clear()
      ..addAll([
        _newModule(
            title: 'Servicios REST con Node.js',
            description:
                'Diseño de límites de servicio, rutas REST, validación de datos '
                'y manejo consistente de errores.',
            duration: '240',
          )
          ..activities.clear()
          ..activities.addAll([
            _newActivity(
              title: 'Construir una API de catálogo',
              description:
                  'Implementa un servicio Node.js con endpoints para crear, '
                  'consultar y actualizar productos. Valida el cuerpo de '
                  'cada petición y devuelve códigos HTTP adecuados.',
              youtubeUrl: 'https://www.youtube.com/watch?v=TlB_eWDSMt4',
            ),
            _newActivity(
              title: 'Definir contratos entre servicios',
              description:
                  'Describe el contrato JSON de dos servicios, sus '
                  'responsabilidades y cómo responderán ante datos inválidos '
                  'o indisponibilidad de una dependencia.',
              youtubeUrl: 'https://www.youtube.com/watch?v=9zUHg7xjIqQ',
            ),
          ]),
        _newModule(
            title: 'Contenedores y despliegue con Docker',
            description:
                'Construcción de imágenes reproducibles, configuración por '
                'entorno y comunicación entre contenedores.',
            duration: '240',
          )
          ..activities.clear()
          ..activities.addAll([
            _newActivity(
              title: 'Crear una imagen Docker para Node.js',
              description:
                  'Escribe un Dockerfile de producción para la API, '
                  'explica cada instrucción y comprueba que la aplicación '
                  'arranque con una configuración externa.',
              youtubeUrl: 'https://www.youtube.com/watch?v=3c-iBn73dDE',
            ),
            _newActivity(
              title: 'Orquestar servicios con Docker Compose',
              description:
                  'Define una API y una base de datos en Docker Compose. '
                  'Incluye red, variables de entorno, volúmenes y una guía '
                  'para levantar y detener el entorno.',
              youtubeUrl: 'https://www.youtube.com/watch?v=DM65_JyGxCo',
            ),
          ]),
      ]);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).text('templateLoaded')),
      ),
    );
  }

  void _addModule() => setState(() => _modules.add(_newModule()));

  void _removeModule(_CourseModuleDraft module) {
    if (_modules.length <= 1) return;
    setState(() {
      _modules.remove(module);
      module.dispose();
    });
  }

  void _addActivity(_CourseModuleDraft module) =>
      setState(() => module.activities.add(_newActivity()));

  void _removeActivity(
    _CourseModuleDraft module,
    _CourseActivityDraft activity,
  ) {
    if (module.activities.length <= 1) return;
    setState(() {
      module.activities.remove(activity);
      activity.dispose();
    });
  }

  String? _requiredValidator(String? value) =>
      value == null || value.trim().isEmpty
      ? AppLocalizations.of(context).text('requiredField')
      : null;

  String? _integerValidator(String? value, {bool required = false}) {
    if (value == null || value.trim().isEmpty) {
      return required
          ? AppLocalizations.of(context).text('requiredField')
          : null;
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < 0) {
      return AppLocalizations.of(context).text('invalidScore');
    }
    return null;
  }

  String? _priceValidator(String? value, {bool required = false}) {
    if (value == null || value.trim().isEmpty) {
      return required
          ? AppLocalizations.of(context).text('requiredField')
          : null;
    }
    final parsed = num.tryParse(value.trim());
    if (parsed == null || !parsed.isFinite || parsed < 0) {
      return AppLocalizations.of(context).text('invalidPrice');
    }
    return null;
  }

  String? _youtubeValidator(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    final host = uri?.host.toLowerCase() ?? '';
    if (uri == null ||
        uri.scheme != 'https' ||
        !(host == 'youtu.be' ||
            host == 'youtube.com' ||
            host.endsWith('.youtube.com'))) {
      return AppLocalizations.of(context).text('invalidYoutubeUrl');
    }
    return null;
  }

  Future<void> _publish() async {
    final strings = AppLocalizations.of(context);
    if (_formKey.currentState?.validate() != true) return;
    if (_countryId == null ||
        _courseLanguageId == null ||
        _offerLanguageId == null ||
        _institutionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.text('referenceDataError'))),
      );
      return;
    }

    final payload = <String, dynamic>{
      'curso': {
        'codigo_interno': _codeController.text.trim(),
        'titulo': _titleController.text.trim(),
        'descripcion_general': _descriptionController.text.trim(),
        'objetivos': _objectivesController.text.trim(),
        'nivel': _level,
        'duracion_horas': _optionalInt(_durationController.text),
        'creditos': _optionalInt(_creditsController.text),
        'idioma_imparticion_id': _courseLanguageId,
        'institucion_id': _institutionId,
      },
      'oferta': {
        'pais_id': _countryId,
        'idioma_oferta_id': _offerLanguageId,
        'moneda_precio': _currencyController.text.trim().toUpperCase(),
        'precio': num.parse(_priceController.text.trim()),
        'precio_original': _optionalNum(_originalPriceController.text),
        'fecha_inicio': _optionalText(_startDateController.text),
        'fecha_fin': _optionalText(_endDateController.text),
        'capacidad_maxima': _optionalInt(_capacityController.text),
        'activa': _offerActive,
      },
      'modulos': _modules
          .map(
            (module) => {
              'id': module.id,
              'titulo': module.title.text.trim(),
              'descripcion': module.description.text.trim(),
              'duracion_estimada_minutos': _optionalInt(module.duration.text),
              'actividades': module.activities
                  .map(
                    (activity) => {
                      'id': activity.id,
                      'titulo': activity.title.text.trim(),
                      'descripcion': activity.description.text.trim(),
                      'tipo': activity.type,
                      'puntaje_maximo':
                          _optionalInt(activity.maxScore.text) ?? 100,
                      'tiempo_estimado_minutos': _optionalInt(
                        activity.estimatedMinutes.text,
                      ),
                      if (widget.courseId == null)
                        'youtube_url': _optionalText(activity.youtubeUrl.text)
                      else
                        'recursos': _editedResources(activity),
                    },
                  )
                  .toList(),
            },
          )
          .toList(),
    };

    setState(() => _publishing = true);
    try {
      final repository = context.read<EducationRepository>();
      if (widget.courseId == null) {
        await repository.createCompleteCourse(payload);
      } else {
        await repository.updateCompleteCourse(widget.courseId!, payload);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(readableError(error))));
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  List<JsonMap> _editedResources(_CourseActivityDraft activity) {
    final resources = activity.resources
        .map((resource) => Map<String, dynamic>.from(resource))
        .toList();
    final url = _optionalText(activity.youtubeUrl.text);
    final youtubeIndex = resources.indexWhere(
      (resource) => resource['id'] == activity.youtubeResourceId,
    );
    if (youtubeIndex >= 0) {
      if (url == null) {
        resources.removeAt(youtubeIndex);
      } else {
        resources[youtubeIndex]['url'] = url;
      }
    } else if (url != null) {
      resources.add({
        'tipo': 'Video',
        'url': url,
        'titulo': activity.title.text.trim(),
        'descripcion': '',
        'formato': 'YouTube',
        'orden': resources.length + 1,
      });
    }
    return resources;
  }

  int? _optionalInt(String value) =>
      value.trim().isEmpty ? null : int.tryParse(value.trim());

  num? _optionalNum(String value) =>
      value.trim().isEmpty ? null : num.tryParse(value.trim());

  String? _optionalText(String value) =>
      value.trim().isEmpty ? null : value.trim();

  Widget _textField(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    int minLines = 1,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    bool readOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        validator: validator,
        minLines: minLines,
        maxLines: maxLines,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        readOnly: readOnly,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _referenceDropdown({
    required String label,
    required List<JsonMap> items,
    required int? value,
    required ValueChanged<int?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: items.map((item) {
          final id = (item['id'] as num).toInt();
          return DropdownMenuItem<int>(
            value: id,
            child: Text(item['nombre'] as String? ?? ''),
          );
        }).toList(),
        onChanged: items.isEmpty ? null : onChanged,
        validator: (selected) => selected == null
            ? AppLocalizations.of(context).text('requiredField')
            : null,
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }

  Widget _moduleCard(
    AppLocalizations strings,
    _CourseModuleDraft module,
    int index,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        initiallyExpanded: true,
        title: Row(
          children: [
            Expanded(
              child: Text(
                module.title.text.trim().isEmpty
                    ? '${strings.text('module')} ${index + 1}'
                    : module.title.text.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: strings.text('removeModule'),
              onPressed: _modules.length <= 1
                  ? null
                  : () => _removeModule(module),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          _textField(
            module.title,
            strings.text('moduleTitle'),
            validator: _requiredValidator,
          ),
          _textField(
            module.description,
            strings.text('moduleDescription'),
            minLines: 2,
            maxLines: 4,
          ),
          _textField(
            module.duration,
            strings.text('estimatedDuration'),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (value) => _integerValidator(value),
          ),
          for (
            var activityIndex = 0;
            activityIndex < module.activities.length;
            activityIndex++
          )
            _activityCard(
              strings,
              module,
              module.activities[activityIndex],
              activityIndex,
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _addActivity(module),
              icon: const Icon(Icons.add),
              label: Text(strings.text('addActivity')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _activityCard(
    AppLocalizations strings,
    _CourseModuleDraft module,
    _CourseActivityDraft activity,
    int index,
  ) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    activity.title.text.trim().isEmpty
                        ? '${strings.text('activity')} ${index + 1}'
                        : activity.title.text.trim(),
                    style: Theme.of(context).textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: strings.text('removeActivity'),
                  onPressed: module.activities.length <= 1
                      ? null
                      : () => _removeActivity(module, activity),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            _textField(
              activity.title,
              strings.text('activityTitle'),
              validator: _requiredValidator,
            ),
            _textField(
              activity.description,
              strings.text('activityDescription'),
              minLines: 2,
              maxLines: 4,
              validator: _requiredValidator,
            ),
            DropdownButtonFormField<String>(
              initialValue: activity.type,
              decoration: InputDecoration(
                labelText: strings.text('activityType'),
                border: const OutlineInputBorder(),
              ),
              items: _activityTypeLabels.entries
                  .map(
                    (entry) => DropdownMenuItem(
                      value: entry.key,
                      child: Text(strings.text(entry.value)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => activity.type = value);
              },
            ),
            const SizedBox(height: 12),
            _textField(
              activity.maxScore,
              strings.text('maximumScore'),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) => _integerValidator(value),
            ),
            _textField(
              activity.estimatedMinutes,
              strings.text('estimatedMinutes'),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) => _integerValidator(value),
            ),
            _textField(
              activity.youtubeUrl,
              strings.text('youtubeUrl'),
              keyboardType: TextInputType.url,
              validator: _youtubeValidator,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    if (_loadingReferences || _loadingCourse) return const LoadingView();
    if (_courseError != null) {
      return ErrorView(message: _courseError!, onRetry: _loadCourseEditor);
    }
    if (_countries.isEmpty || _languages.isEmpty || _institutions.isEmpty) {
      return ErrorView(
        message: _referenceError ?? strings.text('referenceDataError'),
        onRetry: _loadReferenceData,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          strings.text(
            widget.courseId == null ? 'createCourse' : 'editingCourse',
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (widget.courseId == null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton.icon(
                      onPressed: _publishing ? null : _loadTemplate,
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: Text(strings.text('loadTestTemplate')),
                    ),
                  ),
                if (_referenceError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _referenceError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _sectionCard(
                  title: strings.text('course'),
                  child: Column(
                    children: [
                      _textField(
                        _codeController,
                        strings.text('courseCode'),
                        validator: _requiredValidator,
                        readOnly: widget.courseId != null,
                      ),
                      _textField(
                        _titleController,
                        strings.text('courseTitle'),
                        validator: _requiredValidator,
                      ),
                      _textField(
                        _descriptionController,
                        strings.text('courseDescription'),
                        minLines: 3,
                        maxLines: 6,
                        validator: _requiredValidator,
                      ),
                      _textField(
                        _objectivesController,
                        strings.text('objectives'),
                        minLines: 2,
                        maxLines: 5,
                        validator: _requiredValidator,
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: _level,
                        decoration: InputDecoration(
                          labelText: strings.text('level'),
                          border: const OutlineInputBorder(),
                        ),
                        items: _levelLabels.entries
                            .map(
                              (entry) => DropdownMenuItem(
                                value: entry.key,
                                child: Text(strings.text(entry.value)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _level = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      _textField(
                        _durationController,
                        strings.text('durationHours'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) => _integerValidator(value),
                      ),
                      _textField(
                        _creditsController,
                        strings.text('credits'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) => _integerValidator(value),
                      ),
                      _referenceDropdown(
                        label: strings.text('courseLanguage'),
                        items: _languages,
                        value: _courseLanguageId,
                        onChanged: (value) => setState(() {
                          _courseLanguageId = value;
                          _offerLanguageId ??= value;
                        }),
                      ),
                      _referenceDropdown(
                        label: strings.text('institution'),
                        items: _institutions,
                        value: _institutionId,
                        onChanged: _selectInstitution,
                      ),
                    ],
                  ),
                ),
                _sectionCard(
                  title: strings.text('offerLanguage'),
                  child: Column(
                    children: [
                      _referenceDropdown(
                        label: strings.text('country'),
                        items: _countries,
                        value: _countryId,
                        onChanged: (value) =>
                            setState(() => _countryId = value),
                      ),
                      _referenceDropdown(
                        label: strings.text('offerLanguage'),
                        items: _languages,
                        value: _offerLanguageId,
                        onChanged: (value) =>
                            setState(() => _offerLanguageId = value),
                      ),
                      _textField(
                        _currencyController,
                        strings.text('currency'),
                        validator: _requiredValidator,
                      ),
                      _textField(
                        _priceController,
                        strings.text('price'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (value) =>
                            _priceValidator(value, required: true),
                      ),
                      _textField(
                        _originalPriceController,
                        strings.text('originalPrice'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (value) => _priceValidator(value),
                      ),
                      _textField(
                        _startDateController,
                        strings.text('startDate'),
                      ),
                      _textField(_endDateController, strings.text('endDate')),
                      _textField(
                        _capacityController,
                        strings.text('capacity'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) => _integerValidator(value),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(strings.text('offerActive')),
                        value: _offerActive,
                        onChanged: _publishing
                            ? null
                            : (value) => setState(() => _offerActive = value),
                      ),
                    ],
                  ),
                ),
                _sectionCard(
                  title: strings.text('modules'),
                  child: Column(
                    children: [
                      for (var index = 0; index < _modules.length; index++)
                        _moduleCard(strings, _modules[index], index),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: OutlinedButton.icon(
                          onPressed: _addModule,
                          icon: const Icon(Icons.add),
                          label: Text(strings.text('addModule')),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _publishing ? null : _publish,
                    icon: _publishing
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.publish),
                    label: Text(
                      strings.text(
                        widget.courseId == null
                            ? 'publishCourse'
                            : 'saveCourseChanges',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CourseModuleDraft {
  _CourseModuleDraft({
    this.id,
    String title = '',
    String description = '',
    String duration = '90',
  }) : title = TextEditingController(text: title),
       description = TextEditingController(text: description),
       duration = TextEditingController(text: duration);

  final int? id;
  final TextEditingController title;
  final TextEditingController description;
  final TextEditingController duration;
  final List<_CourseActivityDraft> activities = [];

  void dispose() {
    title.dispose();
    description.dispose();
    duration.dispose();
    for (final activity in activities) {
      activity.dispose();
    }
  }
}

class _CourseActivityDraft {
  _CourseActivityDraft({
    this.id,
    String title = '',
    String description = '',
    String youtubeUrl = '',
    this.youtubeResourceId,
    List<JsonMap> resources = const [],
    this.type = 'Tarea',
    String maxScore = '100',
    String estimatedMinutes = '45',
  }) : title = TextEditingController(text: title),
       description = TextEditingController(text: description),
       maxScoreController = TextEditingController(text: maxScore),
       estimatedMinutesController = TextEditingController(
         text: estimatedMinutes,
       ),
       youtubeUrl = TextEditingController(text: youtubeUrl),
       resources = List<JsonMap>.of(resources);

  final int? id;
  final int? youtubeResourceId;
  final List<JsonMap> resources;
  final TextEditingController title;
  final TextEditingController description;
  final TextEditingController maxScoreController;
  final TextEditingController estimatedMinutesController;
  final TextEditingController youtubeUrl;
  TextEditingController get maxScore => maxScoreController;
  TextEditingController get estimatedMinutes => estimatedMinutesController;
  String type;

  void dispose() {
    title.dispose();
    description.dispose();
    maxScoreController.dispose();
    estimatedMinutesController.dispose();
    youtubeUrl.dispose();
  }
}
